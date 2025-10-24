#!/usr/bin/env python3
"""
Modbus Slave for Ultrasonic Distance Sensor
Uses pymodbus 2.5.3 to create a Modbus TCP slave that reads ultrasonic sensor data
and calculates fluid volume in a cylindrical container.
"""

import argparse
import threading
import time
import math
import logging
from gpiozero import DigitalOutputDevice, DigitalInputDevice
from pymodbus.server.sync import StartTcpServer
from pymodbus.device import ModbusDeviceIdentification
from pymodbus.datastore import ModbusSequentialDataBlock, ModbusSparseDataBlock
from pymodbus.datastore import ModbusSlaveContext, ModbusServerContext

# Container specifications
CONTAINER_HEIGHT_INCHES = 3.5
CONTAINER_DIAMETER_INCHES = 2.8
CONTAINER_RADIUS_INCHES = CONTAINER_DIAMETER_INCHES / 2
MAX_VOLUME_OZ = 10
ML_PER_OZ = 29.5735  # milliliters per fluid ounce
MAX_VOLUME_ML = MAX_VOLUME_OZ * ML_PER_OZ

# Modbus register addresses
ADDR_MEASUREMENT_CYCLE = 0  # Input register 30001
ADDR_VOLUME = 1             # Input register 30002

class UltrasonicSensor:
    """Handles ultrasonic sensor measurements"""
    
    def __init__(self, trigger_pin, echo_pin):
        self.trigger_pin = DigitalOutputDevice(trigger_pin)
        self.echo_pin = DigitalInputDevice(echo_pin)
        self.last_distance = 0
        self.measurement_cycle_ms = 100  # Default 100ms
        
    def measure_distance(self):
        """Measure distance in inches using ultrasonic sensor"""
        try:
            # Make sure echo pin is low before starting
            if self.echo_pin.is_active:
                time.sleep(0.01)
                if self.echo_pin.is_active:
                    return None
            
            # Generate trigger pulse (10 microseconds)
            self.trigger_pin.on()
            time.sleep(0.00001)  # 10 microseconds
            self.trigger_pin.off()
            
            # Wait for echo to start (with timeout)
            timeout = time.time() + 0.05  # 50ms timeout
            while time.time() < timeout:
                if self.echo_pin.is_active:
                    break
                time.sleep(0.000001)
            else:
                return None  # No echo detected
            
            # Record when echo starts
            echo_start = time.time()
            
            # Wait for echo to end (with timeout)
            timeout = time.time() + 0.05  # 50ms timeout
            while time.time() < timeout:
                if not self.echo_pin.is_active:
                    break
                time.sleep(0.000001)
            else:
                return None  # Echo timeout
            
            # Calculate distance from echo duration
            echo_duration = time.time() - echo_start
            echo_duration_us = echo_duration * 1000000
            distance_inches = echo_duration_us / 148  # Standard ultrasonic formula
            
            # Sanity check on distance (0 to container height)
            if 0 <= distance_inches <= CONTAINER_HEIGHT_INCHES:
                self.last_distance = distance_inches
                return distance_inches
            else:
                return self.last_distance
                
        except Exception as e:
            logging.error(f"Error measuring distance: {e}")
            return self.last_distance
    
    def calculate_volume(self, distance_from_top):
        """Calculate volume of fluid in container based on distance from top"""
        if distance_from_top is None:
            return 0
        
        # Calculate fluid height
        fluid_height = CONTAINER_HEIGHT_INCHES - distance_from_top
        
        # Ensure fluid height is within valid range
        if fluid_height < 0:
            fluid_height = 0
        elif fluid_height > CONTAINER_HEIGHT_INCHES:
            fluid_height = CONTAINER_HEIGHT_INCHES
        
        # Calculate volume of cylinder: V = π * r² * h
        volume_cubic_inches = math.pi * (CONTAINER_RADIUS_INCHES ** 2) * fluid_height
        
        # Convert cubic inches to fluid ounces (1 cubic inch = 0.554113 fl oz)
        volume_oz = volume_cubic_inches * 0.554113
        
        # Convert to milliliters
        volume_ml = volume_oz * ML_PER_OZ
        
        # Cap at maximum volume
        if volume_ml > MAX_VOLUME_ML:
            volume_ml = MAX_VOLUME_ML
        
        return int(volume_ml)
    
    def cleanup(self):
        """Clean up GPIO resources"""
        self.trigger_pin.close()
        self.echo_pin.close()


class ModbusSensorSlave:
    """Modbus slave that provides sensor data"""
    
    def __init__(self, address, trigger_pin, echo_pin):
        self.address = address
        self.trigger_pin = trigger_pin
        self.echo_pin = echo_pin
        
        self.sensor = UltrasonicSensor(self.trigger_pin, self.echo_pin)
        self.running = False
        self.measurement_thread = None
        
        # Initialize Modbus data store
        self.setup_datastore()
        
    def setup_datastore(self):
        """Setup Modbus datastore with initial values"""
        # Create data blocks for different register types
        # We're using input registers (function code 4) for read-only data
        di = ModbusSequentialDataBlock(0, [0]*10)  # Discrete Inputs
        co = ModbusSequentialDataBlock(0, [0]*10)  # Coils
        hr = ModbusSequentialDataBlock(0, [0]*10)  # Holding Registers
        ir = ModbusSequentialDataBlock(0, [100, 0])  # Input Registers: [cycle_ms, volume_ml]
        
        # Create slave context
        self.slave_context = ModbusSlaveContext(
            di=di,
            co=co,
            hr=hr,
            ir=ir
        )
        
        # Create server context
        self.server_context = ModbusServerContext(
            slaves=self.slave_context,
            single=True
        )
        
    def update_registers(self):
        """Update Modbus registers with sensor data"""
        # Measure distance
        distance = self.sensor.measure_distance()
        
        if distance is not None:
            # Calculate volume
            volume_ml = self.sensor.calculate_volume(distance)
            
            # Update input registers
            self.slave_context.setValues(4, ADDR_MEASUREMENT_CYCLE, [self.sensor.measurement_cycle_ms])
            self.slave_context.setValues(4, ADDR_VOLUME, [volume_ml])
    
    def measurement_loop(self):
        """Continuous measurement loop running in separate thread"""
        while self.running:
            try:
                self.update_registers()
                time.sleep(self.sensor.measurement_cycle_ms / 1000.0)
            except Exception as e:
                logging.error(f"Error in measurement loop: {e}")
                time.sleep(0.1)
    
    def start(self):
        """Start the Modbus slave server"""
        try:
            # Start measurement thread
            self.running = True
            self.measurement_thread = threading.Thread(target=self.measurement_loop)
            self.measurement_thread.daemon = True
            self.measurement_thread.start()
            
            # Parse address
            if ':' in self.address:
                host, port = self.address.split(':')
                port = int(port)
            else:
                host = self.address
                port = 502  # Default Modbus port
            
            logging.info(f"Starting Modbus server on {host}:{port} (GPIO trigger={self.trigger_pin}, echo={self.echo_pin})")
            
            # Start Modbus server
            StartTcpServer(self.server_context, address=(host, port))
            
        except KeyboardInterrupt:
            pass
        except Exception as e:
            logging.error(f"Error starting server: {e}")
        finally:
            self.stop()
    
    def stop(self):
        """Stop the server and clean up"""
        self.running = False
        if self.measurement_thread:
            self.measurement_thread.join(timeout=2)
        self.sensor.cleanup()


def main():
    """Main entry point"""
    parser = argparse.ArgumentParser(
        description='Modbus slave for ultrasonic distance sensor'
    )
    parser.add_argument(
        '--addr',
        required=True,
        help='Address to listen on (e.g., 0.0.0.0:502 or localhost:5020)'
    )
    parser.add_argument(
        '--trigger',
        required=True,
        type=int,
        help='GPIO pin for ultrasonic trigger pulse'
    )
    parser.add_argument(
        '--echo',
        required=True,
        type=int,
        help='GPIO pin for ultrasonic echo response'
    )
    parser.add_argument(
        '--debug',
        action='store_true',
        help='Enable debug logging'
    )
    
    args = parser.parse_args()
    
    # Setup logging
    log_level = logging.DEBUG if args.debug else logging.INFO
    logging.basicConfig(
        level=log_level,
        format='%(asctime)s - %(levelname)s - %(message)s'
    )
    
    # Create and start Modbus slave
    slave = ModbusSensorSlave(args.addr, args.trigger, args.echo)
    
    try:
        slave.start()
    except Exception as e:
        logging.error(f"Failed to start Modbus slave: {e}")
        return 1
    
    return 0


if __name__ == "__main__":
    exit(main())
