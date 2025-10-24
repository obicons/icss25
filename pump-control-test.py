"""
Pump Control Test Program

This program controls pumps (p0, p1) and valves (v0, v1) with safety interlocks:
- p0 can only turn on if v0 is open first
- p1 can only turn on if v1 is open first

Device mapping:
- p0: 172.16.0.2:502 (pump 0)
- p1: 172.16.0.3:502 (pump 1) 
- v0: 172.16.0.4:502 (valve 0)
- v1: 172.16.0.5:502 (valve 1)

Usage: python3 pump-control-test.py <command> [device]
"""

import argparse
import sys
import time
from pymodbus.client.sync import ModbusTcpClient

# Device configuration
DEVICES = {
    'p0': {'ip': '172.16.0.2', 'port': 502, 'type': 'pump', 'valve': 'v0'},
    'p1': {'ip': '172.16.0.3', 'port': 502, 'type': 'pump', 'valve': 'v1'},
    'v0': {'ip': '172.16.0.4', 'port': 502, 'type': 'valve', 'pump': 'p0'},
    'v1': {'ip': '172.16.0.5', 'port': 502, 'type': 'valve', 'pump': 'p1'}
}

COIL_ADDRESS = 0  # All devices use coil address 0


class PumpController:
    """Manages pump and valve operations with safety interlocks"""
    
    def __init__(self):
        self.clients = {}
    
    def connect_device(self, device):
        """Connect to a specific device"""
        if device not in DEVICES:
            raise ValueError(f"Unknown device: {device}")
        
        config = DEVICES[device]
        client = ModbusTcpClient(config['ip'], port=config['port'])
        
        if not client.connect():
            raise ConnectionError(f"Failed to connect to {device} at {config['ip']}:{config['port']}")
        
        self.clients[device] = client
        return client
    
    def disconnect_all(self):
        """Disconnect from all devices"""
        for client in self.clients.values():
            client.close()
        self.clients.clear()
    
    def read_device_state(self, device):
        """Read the current state of a device"""
        if device not in self.clients:
            self.connect_device(device)
        
        client = self.clients[device]
        result = client.read_coils(COIL_ADDRESS, 1, unit=1)
        
        if result.isError():
            raise RuntimeError(f"Error reading {device}: {result}")
        
        return result.bits[0]
    
    def write_device_state(self, device, state):
        """Write state to a device"""
        if device not in self.clients:
            self.connect_device(device)
        
        client = self.clients[device]
        result = client.write_coil(COIL_ADDRESS, bool(state), unit=1)
        
        if result.isError():
            raise RuntimeError(f"Error writing to {device}: {result}")
        
        return True
    
    def get_valve_states(self):
        """Read current states of both valves"""
        v0_state = self.read_device_state('v0')
        v1_state = self.read_device_state('v1')
        
        print(f"Valve states: v0={'OPEN' if v0_state else 'CLOSED'}, v1={'OPEN' if v1_state else 'CLOSED'}")
        return v0_state, v1_state
    
    def get_pump_states(self):
        """Read current states of both pumps"""
        p0_state = self.read_device_state('p0')
        p1_state = self.read_device_state('p1')
        
        print(f"Pump states: p0={'ON' if p0_state else 'OFF'}, p1={'ON' if p1_state else 'OFF'}")
        return p0_state, p1_state
    
    def turn_on_pump(self, pump):
        """Turn on a pump with safety interlock"""
        if pump not in ['p0', 'p1']:
            raise ValueError(f"Invalid pump: {pump}. Must be 'p0' or 'p1'")
        
        valve = DEVICES[pump]['valve']
        
        print(f"Attempting to turn on {pump}...")
        print(f"Safety check: {pump} requires {valve} to be open first")
        
        # Read valve states first
        print("\nReading valve states...")
        v0_state, v1_state = self.get_valve_states()
        
        # Check if the required valve is open
        valve_state = self.read_device_state(valve)
        
        if not valve_state:
            print(f"\n⚠️  Safety interlock: {valve} is CLOSED!")
            print(f"Opening {valve} first...")
            
            # Open the valve
            self.write_device_state(valve, True)
            time.sleep(0.5)  # Small delay for valve to respond
            
            # Verify valve opened
            valve_state = self.read_device_state(valve)
            if valve_state:
                print(f"✓ {valve} is now OPEN")
            else:
                raise RuntimeError(f"Failed to open {valve}")
        else:
            print(f"✓ {valve} is already OPEN")
        
        # Now turn on the pump
        print(f"\nTurning on {pump}...")
        self.write_device_state(pump, True)
        time.sleep(0.5)
        
        # Verify pump started
        pump_state = self.read_device_state(pump)
        if pump_state:
            print(f"✓ {pump} is now ON")
        else:
            raise RuntimeError(f"Failed to turn on {pump}")
        
        print(f"\n🎉 {pump} successfully started with {valve} open!")
    
    def turn_off_device(self, device):
        """Turn off a device"""
        if device not in DEVICES:
            raise ValueError(f"Unknown device: {device}")
        
        print(f"Turning off {device}...")
        self.write_device_state(device, False)
        time.sleep(0.5)
        
        # Verify device turned off
        state = self.read_device_state(device)
        if not state:
            print(f"✓ {device} is now OFF")
        else:
            print(f"⚠️  Warning: {device} may still be ON")
    
    def turn_on_valve(self, valve):
        """Turn on a valve"""
        if valve not in ['v0', 'v1']:
            raise ValueError(f"Invalid valve: {valve}. Must be 'v0' or 'v1'")
        
        print(f"Opening {valve}...")
        self.write_device_state(valve, True)
        time.sleep(0.5)
        
        # Verify valve opened
        state = self.read_device_state(valve)
        if state:
            print(f"✓ {valve} is now OPEN")
        else:
            print(f"⚠️  Warning: {valve} may still be CLOSED")
    
    def show_all_status(self):
        """Display status of all devices"""
        print("=== System Status ===")
        
        print("\nValves:")
        try:
            v0_state, v1_state = self.get_valve_states()
        except Exception as e:
            print(f"Error reading valves: {e}")
        
        print("\nPumps:")
        try:
            p0_state, p1_state = self.get_pump_states()
        except Exception as e:
            print(f"Error reading pumps: {e}")
        
        print("\nSafety Status:")
        try:
            v0_state = self.read_device_state('v0')
            v1_state = self.read_device_state('v1')
            
            p0_safe = "✓ SAFE" if v0_state else "⚠️  BLOCKED (v0 closed)"
            p1_safe = "✓ SAFE" if v1_state else "⚠️  BLOCKED (v1 closed)"
            
            print(f"p0 can start: {p0_safe}")
            print(f"p1 can start: {p1_safe}")
        except Exception as e:
            print(f"Error checking safety status: {e}")


def main():
    parser = argparse.ArgumentParser(
        description='Pump Control Test Program',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Commands:
  <pump>        - Turn on pump (p0 or p1) with safety interlock
  <pump>-off    - Turn off pump (p0-off or p1-off)
  <valve>       - Turn on valve (v0 or v1)
  <valve>-off   - Turn off valve (v0-off or v1-off)
  off <device>  - Turn off device (p0, p1, v0, or v1)
  valve <valve> - Turn on valve (v0 or v1)
  status        - Show status of all devices
  
Examples:
  python3 pump-control-test.py p0         # Turn on pump 0 (opens v0 first if needed)
  python3 pump-control-test.py p1         # Turn on pump 1 (opens v1 first if needed)
  python3 pump-control-test.py p0-off     # Turn off pump 0
  python3 pump-control-test.py p1-off     # Turn off pump 1
  python3 pump-control-test.py v0         # Open valve 0
  python3 pump-control-test.py v0-off     # Close valve 0
  python3 pump-control-test.py v1         # Open valve 1
  python3 pump-control-test.py v1-off     # Close valve 1
  python3 pump-control-test.py status     # Show all device states
        """
    )
    
    parser.add_argument('command',
                        help='Command to execute: p0, p1, off <device>, valve <valve>, or status')
    parser.add_argument('device', nargs='?',
                        help='Device to control (for off/valve commands)')
    
    args = parser.parse_args()
    
    controller = PumpController()
    
    try:
        if args.command == 'status':
            controller.show_all_status()
        
        elif args.command in ['p0', 'p1']:
            # Direct pump commands
            controller.turn_on_pump(args.command)
        
        elif args.command in ['p0-off', 'p1-off']:
            # Direct pump off commands
            pump = args.command.replace('-off', '')
            controller.turn_off_device(pump)
        
        elif args.command in ['v0', 'v1']:
            # Direct valve open commands
            controller.turn_on_valve(args.command)
        
        elif args.command in ['v0-off', 'v1-off']:
            # Direct valve off commands
            valve = args.command.replace('-off', '')
            controller.turn_off_device(valve)
        
        elif args.command == 'off':
            if not args.device:
                print("Error: 'off' command requires a device (p0, p1, v0, v1)")
                sys.exit(1)
            
            if args.device not in DEVICES:
                print(f"Error: Unknown device {args.device}")
                sys.exit(1)
            
            controller.turn_off_device(args.device)
        
        elif args.command == 'valve':
            if not args.device:
                print("Error: 'valve' command requires a valve (v0 or v1)")
                sys.exit(1)
            
            if args.device not in ['v0', 'v1']:
                print(f"Error: 'valve' command only works with valves (v0, v1), not {args.device}")
                sys.exit(1)
            
            controller.turn_on_valve(args.device)
        
        else:
            print(f"Error: Unknown command '{args.command}'")
            print("Valid commands: p0, p1, p0-off, p1-off, v0, v1, v0-off, v1-off, off <device>, valve <valve>, status")
            sys.exit(1)
    
    except Exception as e:
        print(f"Error: {e}")
        sys.exit(1)
    
    finally:
        controller.disconnect_all()


if __name__ == '__main__':
    main()
