#!/usr/bin/env python3
"""
Modbus Proxy Server
Forwards Modbus requests from master to slaves on 172.16.0.x network
Listens on 172.16.1.x addresses and forwards to corresponding 172.16.0.x addresses
All outgoing connections to slaves originate from the proxy's own address (172.16.1.x)
"""

import asyncio
import logging
import socket
import struct
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.transaction import ModbusSocketFramer

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Mapping of proxy addresses to slave addresses
PROXY_TO_SLAVE_MAP = {
    '172.16.1.2': '172.16.0.2',  # p0 - pump
    '172.16.1.3': '172.16.0.3',  # p1 - pump
    '172.16.1.4': '172.16.0.4',  # v0 - valve
    '172.16.1.5': '172.16.0.5',  # v1 - valve
    '172.16.1.8': '172.16.0.8',  # d0 - volume sensor
    '172.16.1.9': '172.16.0.9',  # d1 - volume sensor
    '172.16.1.10': '172.16.0.10', # d2 - volume sensor
}

class BoundModbusTcpClient(ModbusTcpClient):
    """Modified ModbusTcpClient that binds to a specific source address"""
    
    def __init__(self, host='127.0.0.1', port=502, source_address=None, **kwargs):
        super().__init__(host=host, port=port, **kwargs)
        self.source_address = source_address
    
    def connect(self):
        """Connect to the modbus tcp server with source address binding"""
        if self.socket:
            return True
        try:
            self.socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            self.socket.settimeout(self.timeout)
            
            # Bind to source address if specified
            if self.source_address:
                self.socket.bind((self.source_address, 0))
                logger.debug(f"Bound to source address {self.source_address}")
            
            self.socket.connect((self.host, self.port))
            self.transaction = ModbusSocketFramer(self, self.client)
            return True
        except socket.error as msg:
            logger.error(f"Connection to ({self.host}, {self.port}) failed: {msg}")
            self.close()
        return False

class ModbusProxyHandler:
    """Custom handler for forwarding Modbus requests"""
    
    def __init__(self, proxy_address, slave_address):
        self.proxy_address = proxy_address
        self.slave_address = slave_address
        self.client = None
        self.connect_to_slave()
    
    def connect_to_slave(self):
        """Establish connection to the slave device from proxy address"""
        try:
            # Use custom client that binds to the proxy's own address
            self.client = BoundModbusTcpClient(
                host=self.slave_address, 
                port=502,
                source_address=self.proxy_address
            )
            
            if self.client.connect():
                logger.info(f"Connected to slave at {self.slave_address} from {self.proxy_address}")
            else:
                logger.error(f"Failed to connect to slave at {self.slave_address}")
        except Exception as e:
            logger.error(f"Error connecting to slave {self.slave_address}: {e}")
    
    def handle_request(self, request_pdu, unit_id):
        """Forward request to slave and return response"""
        if not self.client or not self.client.is_socket_open():
            self.connect_to_slave()
        
        if not self.client or not self.client.is_socket_open():
            logger.error(f"Cannot forward request - no connection to slave {self.slave_address}")
            return None
        
        try:
            # Parse the request to determine the function code
            function_code = request_pdu[0]
            
            logger.debug(f"Processing function code {function_code:02x} for {self.slave_address}")
            
            if function_code == 0x01:  # Read Coils
                address = struct.unpack('>H', request_pdu[1:3])[0]
                count = struct.unpack('>H', request_pdu[3:5])[0]
                response = self.client.read_coils(address, count, unit=unit_id)
                
            elif function_code == 0x05:  # Write Single Coil
                address = struct.unpack('>H', request_pdu[1:3])[0]
                value = struct.unpack('>H', request_pdu[3:5])[0]
                response = self.client.write_coil(address, value == 0xFF00, unit=unit_id)
                
            elif function_code == 0x04:  # Read Input Registers
                address = struct.unpack('>H', request_pdu[1:3])[0]
                count = struct.unpack('>H', request_pdu[3:5])[0]
                response = self.client.read_input_registers(address, count, unit=unit_id)
                
            elif function_code == 0x03:  # Read Holding Registers
                address = struct.unpack('>H', request_pdu[1:3])[0]
                count = struct.unpack('>H', request_pdu[3:5])[0]
                response = self.client.read_holding_registers(address, count, unit=unit_id)
                
            elif function_code == 0x06:  # Write Single Register
                address = struct.unpack('>H', request_pdu[1:3])[0]
                value = struct.unpack('>H', request_pdu[3:5])[0]
                response = self.client.write_register(address, value, unit=unit_id)
                
            elif function_code == 0x10:  # Write Multiple Registers
                address = struct.unpack('>H', request_pdu[1:3])[0]
                count = struct.unpack('>H', request_pdu[3:5])[0]
                byte_count = request_pdu[5]
                values = []
                for i in range(count):
                    offset = 6 + (i * 2)
                    values.append(struct.unpack('>H', request_pdu[offset:offset+2])[0])
                response = self.client.write_registers(address, values, unit=unit_id)
                
            else:
                logger.warning(f"Unsupported function code: {function_code}")
                return None
            
            if response and not response.isError():
                # Build response PDU manually to ensure correct format
                response_pdu = bytearray()
                
                # Always start with the function code
                response_pdu.append(function_code)
                
                if function_code == 0x01:  # Read Coils
                    if hasattr(response, 'bits'):
                        byte_count = (len(response.bits) + 7) // 8
                        response_pdu.append(byte_count)
                        # Pack bits into bytes
                        for i in range(0, len(response.bits), 8):
                            byte_val = 0
                            for j in range(8):
                                if i + j < len(response.bits) and response.bits[i + j]:
                                    byte_val |= (1 << j)
                            response_pdu.append(byte_val)
                    else:
                        logger.error(f"Invalid response structure for Read Coils")
                        return None
                
                elif function_code == 0x05:  # Write Single Coil
                    # Echo back the address and value from the request
                    response_pdu.extend(request_pdu[1:5])
                
                elif function_code in [0x03, 0x04]:  # Read Registers
                    if hasattr(response, 'registers'):
                        response_pdu.append(len(response.registers) * 2)
                        for reg in response.registers:
                            response_pdu.extend(struct.pack('>H', reg))
                    else:
                        logger.error(f"Invalid response structure for Read Registers")
                        return None
                
                elif function_code == 0x06:  # Write Single Register
                    # Echo back the address and value from the request
                    response_pdu.extend(request_pdu[1:5])
                
                elif function_code == 0x10:  # Write Multiple Registers
                    # Echo back the address and count from the request
                    response_pdu.extend(request_pdu[1:5])
                
                logger.debug(f"Built response PDU: {response_pdu.hex()}")
                return bytes(response_pdu)
            else:
                logger.error(f"Error response from slave: {response}")
                if response and response.isError():
                    # Return exception response
                    return bytes([function_code | 0x80, response.exception_code])
                return None
                
        except Exception as e:
            logger.error(f"Error forwarding request to slave {self.slave_address}: {e}")
            import traceback
            traceback.print_exc()
            return None
    
    def close(self):
        """Close connection to slave"""
        if self.client:
            self.client.close()

class ModbusProxyProtocol(asyncio.Protocol):
    """Custom protocol for handling Modbus TCP connections"""
    
    def __init__(self, handler):
        self.handler = handler
        self.transport = None
        self.buffer = b''
    
    def connection_made(self, transport):
        self.transport = transport
        peer = transport.get_extra_info('peername')
        logger.info(f"Connection from {peer} to proxy {self.handler.proxy_address}")
    
    def data_received(self, data):
        """Handle incoming Modbus TCP data"""
        self.buffer += data
        
        while len(self.buffer) >= 6:  # Minimum MBAP header size
            # Parse MBAP header
            transaction_id = struct.unpack('>H', self.buffer[0:2])[0]
            protocol_id = struct.unpack('>H', self.buffer[2:4])[0]
            length = struct.unpack('>H', self.buffer[4:6])[0]
            
            if protocol_id != 0:  # Not Modbus protocol
                logger.error("Invalid protocol ID")
                self.buffer = b''
                break
            
            if len(self.buffer) < 6 + length:  # Not enough data yet
                break
            
            # Extract complete message
            message = self.buffer[:6 + length]
            self.buffer = self.buffer[6 + length:]
            
            # Extract unit ID and PDU
            unit_id = message[6]
            pdu = message[7:]
            
            logger.debug(f"Received request - Transaction: {transaction_id}, Unit: {unit_id}, Function: {pdu[0] if pdu else 'empty'}")
            
            # Forward to slave
            response_pdu = self.handler.handle_request(pdu, unit_id)
            
            if response_pdu:
                # Build response message with same transaction ID
                response_length = len(response_pdu) + 1  # +1 for unit ID
                response_message = struct.pack('>HHH', transaction_id, 0, response_length)
                response_message += struct.pack('B', unit_id)
                response_message += response_pdu
                
                self.transport.write(response_message)
                logger.debug(f"Sent response for transaction {transaction_id}, length: {len(response_pdu)}")
            else:
                # Send Modbus exception response
                exception_pdu = bytes([pdu[0] | 0x80, 0x0B])  # Gateway target device failed to respond
                response_length = len(exception_pdu) + 1
                response_message = struct.pack('>HHH', transaction_id, 0, response_length)
                response_message += struct.pack('B', unit_id)
                response_message += exception_pdu
                self.transport.write(response_message)
                logger.warning(f"Sent exception response for transaction {transaction_id}")
    
    def connection_lost(self, exc):
        logger.info(f"Connection closed to proxy {self.handler.proxy_address}")

async def run_proxy_server(proxy_address, slave_address):
    """Run a single proxy server instance"""
    handler = ModbusProxyHandler(proxy_address, slave_address)
    
    loop = asyncio.get_event_loop()
    
    # Create server socket with SO_REUSEADDR option
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    sock.bind((proxy_address, 502))
    sock.listen(5)
    sock.setblocking(False)
    
    server = await loop.create_server(
        lambda: ModbusProxyProtocol(handler),
        sock=sock
    )
    
    logger.info(f"Proxy server listening on {proxy_address}:502 -> forwarding to {slave_address}:502")
    return server

async def main():
    """Main function to start all proxy servers"""
    servers = []
    
    # Create a proxy server for each mapping
    for proxy_addr, slave_addr in PROXY_TO_SLAVE_MAP.items():
        try:
            server = await run_proxy_server(proxy_addr, slave_addr)
            servers.append(server)
        except Exception as e:
            logger.error(f"Failed to start proxy server on {proxy_addr}: {e}")
            import traceback
            traceback.print_exc()
    
    if not servers:
        logger.error("No proxy servers started!")
        return
    
    logger.info(f"Started {len(servers)} proxy servers")
    logger.info("Proxy servers running. Press Ctrl+C to stop.")
    
    try:
        # Keep the servers running
        await asyncio.Future()
    except KeyboardInterrupt:
        logger.info("Shutting down proxy servers...")
        for server in servers:
            server.close()
            await server.wait_closed()

if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        logger.info("Program terminated by user")
