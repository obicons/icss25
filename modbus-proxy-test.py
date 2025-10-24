#!/usr/bin/env python3
"""
Modbus Proxy Test Client with Source Address Binding
Tests the Modbus proxy by sending commands from 172.16.0.1 (master address)
to control pumps/valves and read sensor values through proxy interfaces.
"""

from pymodbus.client.sync import ModbusTcpClient
import socket
import sys
import signal
import time

# Monkey-patch the ModbusTcpClient to bind to source address
original_connect = ModbusTcpClient.connect

def connect_with_source(self):
    """Modified connect that binds to source address first"""
    if self.socket:
        return True
    try:
        self.socket = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self.socket.settimeout(self.timeout)
        
        # Bind to source address if we have one
        if hasattr(self, 'source_address') and self.source_address:
            self.socket.bind((self.source_address, 0))
            print(f"    Bound to source address {self.source_address}")
        
        self.socket.connect((self.host, self.port))
        return True
    except socket.error as msg:
        print(f"    Connection to ({self.host}, {self.port}) failed: {msg}")
        self.close()
    return False

# Apply the monkey patch
ModbusTcpClient.connect = connect_with_source

class ModbusProxyController:
    def __init__(self):
        # Master address to bind outgoing connections
        self.master_address = '172.16.0.1'
        
        # Device mappings to proxy addresses
        self.devices = {
            'p0': {'ip': '172.16.1.2', 'name': 'Pump 0', 'type': 'coil'},
            'p1': {'ip': '172.16.1.3', 'name': 'Pump 1', 'type': 'coil'},
            'v0': {'ip': '172.16.1.4', 'name': 'Valve 0', 'type': 'coil'},
            'v1': {'ip': '172.16.1.5', 'name': 'Valve 1', 'type': 'coil'},
            'd0': {'ip': '172.16.1.8', 'name': 'Distance Sensor 0', 'type': 'sensor'},
            'd1': {'ip': '172.16.1.9', 'name': 'Distance Sensor 1', 'type': 'sensor'},
            'd2': {'ip': '172.16.1.10', 'name': 'Distance Sensor 2', 'type': 'sensor'}
        }
        
        # Modbus clients for each device
        self.clients = {}
        self.running = True
        
        # Initialize connections
        self.connect_all()
    
    def connect_all(self):
        """Connect to all proxy endpoints from master address"""
        print(f"\nConnecting to Modbus proxy endpoints from {self.master_address}...")
        print("=" * 60)
        
        for device_id, device_info in self.devices.items():
            try:
                print(f"Connecting to {device_id} ({device_info['name']})...")
                
                # Create standard client but add source_address attribute
                client = ModbusTcpClient(device_info['ip'], port=502)
                client.source_address = self.master_address
                
                if client.connect():
                    self.clients[device_id] = client
                    print(f"  ✓ Connected to {device_info['ip']}:502")
                else:
                    print(f"  ✗ Failed to connect to {device_info['ip']}:502")
            except Exception as e:
                print(f"  ✗ Error: {e}")
        
        print("=" * 60)
        print(f"Connected to {len(self.clients)}/{len(self.devices)} devices")
    
    def cleanup(self):
        """Turn off all devices and close connections"""
        print("\nCleaning up...")
        
        # Turn off all coils (pumps and valves)
        for device_id, client in self.clients.items():
            if device_id in ['p0', 'p1', 'v0', 'v1']:
                try:
                    result = client.write_coil(0, False, unit=1)
                    if result and hasattr(result, 'isError'):
                        if not result.isError():
                            print(f"  {device_id} ({self.devices[device_id]['name']}) turned OFF")
                        elif "Unable to decode" in str(result):
                            print(f"  {device_id} ({self.devices[device_id]['name']}) turned OFF (decode warning)")
                    else:
                        print(f"  {device_id} ({self.devices[device_id]['name']}) turned OFF")
                except:
                    pass
        
        # Close all connections
        for device_id, client in self.clients.items():
            try:
                client.close()
                print(f"  Disconnected from {device_id}")
            except:
                pass
    
    def handle_set_command(self, parts):
        """Handle 'set' commands for pumps and valves"""
        if len(parts) != 3:
            print("Error: Invalid syntax. Use 'set <device> <on|off>'")
            return
        
        _, device_id, state = parts
        
        # Validate device
        if device_id not in ['p0', 'p1', 'v0', 'v1']:
            print(f"Error: Unknown device '{device_id}'. Available devices: p0, p1, v0, v1")
            return
        
        # Check connection
        if device_id not in self.clients:
            print(f"Error: Not connected to {device_id}")
            return
        
        # Validate state
        if state not in ['on', 'off']:
            print(f"Error: Invalid state '{state}'. Use 'on' or 'off'")
            return
        
        # Execute Modbus command
        client = self.clients[device_id]
        value = True if state == 'on' else False
        
        try:
            result = client.write_coil(0, value, unit=1)
            
            # Check if the command worked despite any decoding issues
            if result and hasattr(result, 'isError'):
                if not result.isError():
                    state_text = "ON" if value else "OFF"
                    print(f"{device_id} ({self.devices[device_id]['name']}) turned {state_text}")
                elif "Unable to decode" in str(result):
                    state_text = "ON" if value else "OFF"
                    print(f"{device_id} ({self.devices[device_id]['name']}) turned {state_text} (response decode warning)")
                else:
                    print(f"Error: Modbus write failed for {device_id}: {result}")
            else:
                # Assume success if we got here without exception
                state_text = "ON" if value else "OFF"
                print(f"{device_id} ({self.devices[device_id]['name']}) turned {state_text}")
        except Exception as e:
            if "Unable to decode" in str(e):
                state_text = "ON" if value else "OFF"
                print(f"{device_id} ({self.devices[device_id]['name']}) turned {state_text} (response decode warning)")
            else:
                print(f"Error: Failed to write to {device_id}: {e}")
    
    def handle_read_command(self, parts):
        """Handle 'read' commands for sensors"""
        if len(parts) < 2:
            print("Error: Invalid syntax. Use 'read <device>' or 'read all'")
            return
        
        if parts[1] == 'all':
            # Read all sensors
            for device_id in ['d0', 'd1', 'd2']:
                self.read_sensor(device_id)
        else:
            device_id = parts[1]
            if device_id not in ['d0', 'd1', 'd2']:
                print(f"Error: Unknown sensor '{device_id}'. Available sensors: d0, d1, d2")
                return
            self.read_sensor(device_id)
    
    def read_sensor(self, device_id):
        """Read values from a specific sensor"""
        if device_id not in self.clients:
            print(f"Error: Not connected to {device_id}")
            return
        
        client = self.clients[device_id]
        device_name = self.devices[device_id]['name']
        
        try:
            # Read input registers (address 0 and 1 for cycle time and volume)
            result = client.read_input_registers(0, 2, unit=1)
            
            if not result.isError():
                cycle_time = result.registers[0]
                volume = result.registers[1]
                
                print(f"\n{device_id} ({device_name}):")
                print(f"  Measurement Cycle: {cycle_time} ms")
                print(f"  Volume: {volume} ml")
                
                # Calculate percentage (assuming 296ml max for 10oz container)
                max_volume = 296
                if volume <= max_volume:
                    percent = (volume * 100) // max_volume
                    print(f"  Container: {percent}% full")
            else:
                print(f"Error: Failed to read from {device_id}: {result}")
        except Exception as e:
            print(f"Error: Failed to read from {device_id}: {e}")
    
    def handle_status_command(self, parts):
        """Show status of all devices"""
        print("\n=== Device Status ===")
        
        # Check coils (pumps and valves)
        for device_id in ['p0', 'p1', 'v0', 'v1']:
            if device_id in self.clients:
                client = self.clients[device_id]
                try:
                    result = client.read_coils(0, 1, unit=1)
                    if not result.isError():
                        state = "ON" if result.bits[0] else "OFF"
                        print(f"{device_id} ({self.devices[device_id]['name']}): {state}")
                    else:
                        print(f"{device_id} ({self.devices[device_id]['name']}): ERROR")
                except:
                    print(f"{device_id} ({self.devices[device_id]['name']}): DISCONNECTED")
            else:
                print(f"{device_id} ({self.devices[device_id]['name']}): NOT CONNECTED")
        
        # Check sensors
        print("\n=== Sensor Status ===")
        for device_id in ['d0', 'd1', 'd2']:
            if device_id in self.clients:
                if self.clients[device_id].is_socket_open():
                    print(f"{device_id} ({self.devices[device_id]['name']}): CONNECTED")
                else:
                    print(f"{device_id} ({self.devices[device_id]['name']}): DISCONNECTED")
            else:
                print(f"{device_id} ({self.devices[device_id]['name']}): NOT CONNECTED")
    
    def handle_test_command(self, parts):
        """Run a test sequence"""
        print("\n=== Running Test Sequence ===")
        print("This will turn each device on and off in sequence...")
        
        test_devices = ['p0', 'p1', 'v0', 'v1']
        
        for device_id in test_devices:
            if device_id not in self.clients:
                print(f"Skipping {device_id} - not connected")
                continue
            
            print(f"\nTesting {device_id} ({self.devices[device_id]['name']})...")
            
            # Turn on
            client = self.clients[device_id]
            try:
                result = client.write_coil(0, True, unit=1)
                if result and hasattr(result, 'isError'):
                    if not result.isError():
                        print(f"  → Turned ON")
                    elif "Unable to decode" in str(result):
                        print(f"  → Turned ON (decode warning)")
                    else:
                        print(f"  → Failed to turn ON: {result}")
                else:
                    print(f"  → Turned ON")
            except Exception as e:
                if "Unable to decode" in str(e):
                    print(f"  → Turned ON (decode warning)")
                else:
                    print(f"  → Error: {e}")
            
            time.sleep(1)
            
            # Turn off
            try:
                result = client.write_coil(0, False, unit=1)
                if result and hasattr(result, 'isError'):
                    if not result.isError():
                        print(f"  → Turned OFF")
                    elif "Unable to decode" in str(result):
                        print(f"  → Turned OFF (decode warning)")
                    else:
                        print(f"  → Failed to turn OFF: {result}")
                else:
                    print(f"  → Turned OFF")
            except Exception as e:
                if "Unable to decode" in str(e):
                    print(f"  → Turned OFF (decode warning)")
                else:
                    print(f"  → Error: {e}")
            
            time.sleep(0.5)
        
        print("\n=== Test Complete ===")
    
    def process_command(self, command):
        """Process a user command"""
        command = command.strip().lower()
        
        if not command:
            return
        
        parts = command.split()
        
        if parts[0] == 'set':
            self.handle_set_command(parts)
        elif parts[0] == 'read':
            self.handle_read_command(parts)
        elif parts[0] == 'status':
            self.handle_status_command(parts)
        elif parts[0] == 'test':
            self.handle_test_command(parts)
        elif parts[0] == 'reconnect':
            self.reconnect()
        elif parts[0] == 'quit':
            print("Exiting...")
            self.running = False
        elif parts[0] in ['help', '?']:
            self.show_help()
        else:
            print(f"Error: Unknown command '{parts[0]}'. Type 'help' for available commands.")
    
    def reconnect(self):
        """Reconnect to all devices"""
        print("Reconnecting to all devices...")
        # Close existing connections
        for client in self.clients.values():
            try:
                client.close()
            except:
                pass
        self.clients.clear()
        # Reconnect
        self.connect_all()
    
    def show_help(self):
        """Display help information"""
        help_text = """
Available commands:
  
  === Control Commands ===
  set p0 on/off    - Control Pump 0 (via proxy 172.16.1.2)
  set p1 on/off    - Control Pump 1 (via proxy 172.16.1.3)
  set v0 on/off    - Control Valve 0 (via proxy 172.16.1.4)
  set v1 on/off    - Control Valve 1 (via proxy 172.16.1.5)
  
  === Sensor Commands ===
  read d0          - Read Distance Sensor 0 (via proxy 172.16.1.8)
  read d1          - Read Distance Sensor 1 (via proxy 172.16.1.9)
  read d2          - Read Distance Sensor 2 (via proxy 172.16.1.10)
  read all         - Read all sensors
  
  === System Commands ===
  status           - Show status of all devices
  test             - Run test sequence (cycles all pumps/valves)
  reconnect        - Reconnect to all devices
  quit             - Turn off all devices and exit
  help             - Show this help message

Network Configuration:
  Master Address: 172.16.0.1 (all connections originate from here)
  
Device mapping (proxy → slave):
  p0: 172.16.1.2 → 172.16.0.2 (Pump 0)
  p1: 172.16.1.3 → 172.16.0.3 (Pump 1)
  v0: 172.16.1.4 → 172.16.0.4 (Valve 0)
  v1: 172.16.1.5 → 172.16.0.5 (Valve 1)
  d0: 172.16.1.8 → 172.16.0.8 (Distance Sensor 0)
  d1: 172.16.1.9 → 172.16.0.9 (Distance Sensor 1)
  d2: 172.16.1.10 → 172.16.0.10 (Distance Sensor 2)

Exit with Ctrl+C or Ctrl+D
"""
        print(help_text)
    
    def run(self):
        """Main command loop"""
        print("\n=== Modbus Proxy Test Client ===")
        print(f"All connections originate from: {self.master_address}")
        print("Type 'help' for available commands")
        
        while self.running:
            try:
                command = input("modbus> ").strip()
                if command:
                    self.process_command(command)
            except EOFError:
                # Handle Ctrl+D
                print("\nEOF detected (Ctrl+D). Exiting...")
                break
            except KeyboardInterrupt:
                # Handle Ctrl+C
                print("\nKeyboard interrupt detected (Ctrl+C). Exiting...")
                break
            except Exception as e:
                print(f"Error: {e}")

def signal_handler(sig, frame):
    """Handle system signals"""
    print(f"\nReceived signal {sig}. Exiting...")
    sys.exit(0)

def main():
    # Set up signal handlers
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)
    
    controller = ModbusProxyController()
    
    try:
        controller.run()
    finally:
        controller.cleanup()
        print("Goodbye!")

if __name__ == "__main__":
    main()
