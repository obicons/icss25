#!/usr/bin/env python3
"""
Modbus Distance Sensor Reader
Reads current values from the ultrasonic sensor Modbus slave using pymodbus 2.5.3
"""

import argparse
import sys
from pymodbus.client.sync import ModbusTcpClient
from pymodbus.exceptions import ConnectionException, ModbusException

# Container specifications (matching the slave)
MAX_VOLUME_ML = 295.735  # ~296ml for 10oz

def read_sensor(host, port=502):
    """Read sensor values from Modbus slave"""
    client = None
    try:
        # Connect to Modbus server
        client = ModbusTcpClient(host, port=port)
        
        if not client.connect():
            print(f"Failed to connect to {host}:{port}")
            return None
        
        # Read input registers 30001-30002 (addresses 0-1)
        # Function code 4 (Read Input Registers)
        result = client.read_input_registers(address=0, count=2, unit=1)
        
        if result.isError():
            print(f"Error reading registers: {result}")
            return None
        
        # Extract values
        cycle_ms = result.registers[0]
        volume_ml = result.registers[1]
        
        return {
            'cycle_ms': cycle_ms,
            'volume_ml': volume_ml
        }
        
    except ConnectionException as e:
        print(f"Connection error: {e}")
        return None
    except ModbusException as e:
        print(f"Modbus error: {e}")
        return None
    except Exception as e:
        print(f"Unexpected error: {e}")
        return None
    finally:
        if client:
            client.close()

def format_output(data, format_type='human'):
    """Format the output based on requested format"""
    if data is None:
        return "No data available"
    
    cycle_ms = data['cycle_ms']
    volume_ml = data['volume_ml']
    
    if format_type == 'json':
        import json
        return json.dumps({
            'measurement_cycle_ms': cycle_ms,
            'volume_ml': volume_ml,
            'volume_percent': round((volume_ml / MAX_VOLUME_ML) * 100, 1)
        }, indent=2)
    
    elif format_type == 'csv':
        percent = round((volume_ml / MAX_VOLUME_ML) * 100, 1)
        return f"measurement_cycle_ms,volume_ml,volume_percent\n{cycle_ms},{volume_ml},{percent}"
    
    elif format_type == 'simple':
        return f"{volume_ml}"
    
    else:  # human-readable
        percent = (volume_ml / MAX_VOLUME_ML) * 100
        oz = volume_ml / 29.5735
        
        output = []
        output.append("=== Distance Sensor Reading ===")
        output.append(f"Measurement Cycle: {cycle_ms} ms")
        output.append(f"Volume: {volume_ml} ml ({oz:.1f} oz)")
        output.append(f"Container: {percent:.1f}% full")
        
        # Visual bar graph
        bar_length = 20
        filled = int(bar_length * percent / 100)
        bar = '█' * filled + '░' * (bar_length - filled)
        output.append(f"Level: [{bar}] {percent:.1f}%")
        
        return '\n'.join(output)

def main():
    parser = argparse.ArgumentParser(
        description='Read values from Modbus distance sensor slave'
    )
    parser.add_argument(
        'host',
        help='Modbus slave host address (e.g., 172.16.0.10 or localhost)'
    )
    parser.add_argument(
        '-p', '--port',
        type=int,
        default=502,
        help='Modbus port (default: 502)'
    )
    parser.add_argument(
        '-f', '--format',
        choices=['human', 'json', 'csv', 'simple'],
        default='human',
        help='Output format (default: human)'
    )
    parser.add_argument(
        '--loop',
        action='store_true',
        help='Continuously read values (press Ctrl+C to stop)'
    )
    parser.add_argument(
        '--interval',
        type=float,
        default=1.0,
        help='Update interval in seconds when using --loop (default: 1.0)'
    )
    
    args = parser.parse_args()
    
    if args.loop:
        import time
        try:
            while True:
                # Clear screen for cleaner output (optional)
                if args.format == 'human':
                    print("\033[2J\033[H")  # Clear screen and move cursor to top
                
                data = read_sensor(args.host, args.port)
                print(format_output(data, args.format))
                
                if args.format != 'human':
                    print()  # Add newline for non-human formats
                
                time.sleep(args.interval)
                
        except KeyboardInterrupt:
            print("\nStopped.")
            return 0
    else:
        # Single reading
        data = read_sensor(args.host, args.port)
        if data:
            print(format_output(data, args.format))
            return 0
        else:
            return 1

if __name__ == "__main__":
    sys.exit(main())
