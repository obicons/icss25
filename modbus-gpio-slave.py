#!/usr/bin/env python3
"""
Modbus GPIO Slave for Raspberry Pi - Simplified Version

This program creates a Modbus slave that controls a single GPIO pin.
The GPIO pin state can be read/written via Modbus coil operations.

Usage: python3 modbus-gpio-slave.py <gpio_pin> [--host HOST] [--port PORT] [--slave-id ID]
"""

import argparse
import logging
import sys
from gpiozero import OutputDevice

try:
    # Imports for pymodbus 2.x
    from pymodbus.server.sync import StartTcpServer
    from pymodbus.datastore import ModbusSlaveContext, ModbusServerContext
    from pymodbus.datastore import ModbusSequentialDataBlock
    from pymodbus.device import ModbusDeviceIdentification
except ImportError as e:
    print(f"Error importing pymodbus: {e}")
    print("Please install pymodbus 2.5.3 with: pip install pymodbus==2.5.3")
    sys.exit(1)


# Global GPIO device
gpio_device = None


class GPIODataStore(ModbusSequentialDataBlock):
    """Simple datastore that controls GPIO on coil 0"""
    
    def __init__(self, gpio_pin):
        global gpio_device
        # Create datastore with 100 coils, all starting as False
        super().__init__(0, [False] * 100)
        gpio_device = OutputDevice(gpio_pin)
        self.gpio_pin = gpio_pin
        logging.info(f"GPIO pin {gpio_pin} initialized")
    
    def setValues(self, address, values):
        """Override to control GPIO when coil 1 is written"""
        global gpio_device
        
        logging.info(f"WRITE: address={address}, values={values}")
        
        # Update the internal datastore first
        super().setValues(address, values)
        
        # If coil 1 was written, control the GPIO
        if address == 1:
            state = bool(values[0])
            if state:
                gpio_device.on()
                logging.info(f"GPIO {self.gpio_pin} turned ON")
            else:
                gpio_device.off()
                logging.info(f"GPIO {self.gpio_pin} turned OFF")
    
    def getValues(self, address, count=1):
        """Override to sync coil 1 with actual GPIO state"""
        global gpio_device
        
        logging.info(f"READ: address={address}, count={count}")
        
        # If reading coil 1, sync with actual GPIO state
        if address == 1:
            actual_state = gpio_device.is_active
            super().setValues(1, [actual_state])
            logging.info(f"GPIO {self.gpio_pin} is {'ON' if actual_state else 'OFF'}")
        
        # Return the requested values
        result = super().getValues(address, count)
        logging.info(f"READ result: {result}")
        return result


def create_modbus_context(gpio_pin):
    """Create Modbus server context with GPIO control"""
    
    # Create our GPIO-controlled coil datastore
    coils = GPIODataStore(gpio_pin)
    
    # Create standard datastores for other function codes
    discrete_inputs = ModbusSequentialDataBlock(0, [False] * 100)
    holding_registers = ModbusSequentialDataBlock(0, [0] * 100)
    input_registers = ModbusSequentialDataBlock(0, [0] * 100)
    
    # Create slave context
    slave_context = ModbusSlaveContext(
        di=discrete_inputs,
        co=coils,  # Our custom GPIO coils
        hr=holding_registers,
        ir=input_registers
    )
    
    return ModbusServerContext(slaves={1: slave_context}, single=False)


def run_server(context, host, port):
    """Run the Modbus TCP server"""
    # Setup device identification
    identity = ModbusDeviceIdentification()
    identity.VendorName = 'Raspberry Pi GPIO'
    identity.ProductCode = 'GPIO-MODBUS'
    identity.VendorUrl = 'https://github.com/your-repo'
    identity.ProductName = 'GPIO Modbus Slave'
    identity.ModelName = 'GPIO Controller'
    identity.MajorMinorRevision = '1.0.0'
    
    # Start the synchronous server
    StartTcpServer(
        context=context,
        identity=identity,
        address=(host, port)
    )


def main():
    parser = argparse.ArgumentParser(
        description='Modbus GPIO Slave for Raspberry Pi',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Examples:
  python3 modbus-gpio-slave.py 18                    # Use GPIO pin 18, default host/port
  python3 modbus-gpio-slave.py 18 --host 172.16.0.2  # Bind to specific IP
  python3 modbus-gpio-slave.py 18 --port 502 --slave-id 1  # Custom port and slave ID
  
Modbus Operations:
  Read Coil 0:    Get current GPIO pin state
  Write Coil 0:   Set GPIO pin HIGH (True) or LOW (False)
        """
    )
    
    parser.add_argument('gpio_pin', type=int, 
                        help='GPIO pin number to control (BCM numbering)')
    parser.add_argument('--host', default='0.0.0.0',
                        help='Host address to bind to (default: 0.0.0.0)')
    parser.add_argument('--port', type=int, default=502,
                        help='Port to listen on (default: 502)')
    parser.add_argument('--slave-id', type=int, default=1,
                        help='Modbus slave ID (default: 1)')
    parser.add_argument('--debug', action='store_true',
                        help='Enable debug logging')
    
    args = parser.parse_args()
    
    # Setup logging
    log_level = logging.DEBUG if args.debug else logging.INFO
    logging.basicConfig(
        level=log_level,
        format='%(asctime)s - %(levelname)s - %(message)s'
    )
    
    # Validate GPIO pin
    if not (1 <= args.gpio_pin <= 40):
        logging.error(f"Invalid GPIO pin {args.gpio_pin}. Must be between 1-40.")
        sys.exit(1)
    
    try:
        # Create Modbus context
        logging.info(f"Initializing Modbus slave on GPIO pin {args.gpio_pin}")
        context = create_modbus_context(args.gpio_pin)
        
        # Start the server
        logging.info(f"Starting Modbus TCP server on {args.host}:{args.port}")
        logging.info(f"Slave ID: {args.slave_id}")
        logging.info(f"GPIO Pin: {args.gpio_pin} (coil address 1)")
        logging.info("Press Ctrl+C to stop...")
        
        # Run the server
        run_server(context, args.host, args.port)
        
    except KeyboardInterrupt:
        logging.info("Shutting down...")
    except Exception as e:
        logging.error(f"Error: {e}")
        sys.exit(1)
    finally:
        # Cleanup GPIO
        global gpio_device
        if gpio_device:
            gpio_device.off()
            logging.info("GPIO cleaned up")


if __name__ == '__main__':
    main()
