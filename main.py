#!/usr/bin/env python3

from gpiozero import LED
import sys
import signal

class GPIOController:
    def __init__(self):
        # Initialize GPIO pins
        self.pins = {
            'p0': LED(4),
            'p1': LED(17),
            'v0': LED(27),
            'v1': LED(22)
        }
        self.running = True
    
    def cleanup(self):
        """Turn off all pins and clean up"""
        print("\nCleaning up...")
        for pin_name, pin in self.pins.items():
            pin.off()
            print(f"GPIO {pin.pin.number} ({pin_name}) turned OFF")
    
    def handle_set_command(self, parts):
        """Handle 'set' commands"""
        if len(parts) != 3:
            print("Error: Invalid syntax. Use 'set <pin> <on|off>'")
            return
        
        _, pin_name, state = parts
        
        # Validate pin name
        if pin_name not in self.pins:
            print(f"Error: Unknown pin '{pin_name}'. Available pins: p0, p1, v0, v1")
            return
        
        # Validate state
        if state not in ['on', 'off']:
            print(f"Error: Invalid state '{state}'. Use 'on' or 'off'")
            return
        
        # Execute command
        pin = self.pins[pin_name]
        if state == 'on':
            pin.on()
            print(f"GPIO {pin.pin.number} ({pin_name}) turned ON")
        else:
            pin.off()
            print(f"GPIO {pin.pin.number} ({pin_name}) turned OFF")
    
    def process_command(self, command):
        """Process a user command"""
        command = command.strip().lower()
        
        if not command:
            return
        
        parts = command.split()
        
        if parts[0] == 'set':
            self.handle_set_command(parts)
        elif parts[0] == 'quit':
            print("Exiting...")
            self.running = False
        elif parts[0] in ['help', '?']:
            self.show_help()
        else:
            print(f"Error: Unknown command '{parts[0]}'. Type 'help' for available commands.")
    
    def show_help(self):
        """Display help information"""
        help_text = """
Available commands:
  set p0 on    - Turn on GPIO 4
  set p0 off   - Turn off GPIO 4
  set p1 on    - Turn on GPIO 17
  set p1 off   - Turn off GPIO 17
  set v0 on    - Turn on GPIO 27
  set v0 off   - Turn off GPIO 27
  set v1 on    - Turn on GPIO 22
  set v1 off   - Turn off GPIO 22
  quit         - Turn off all pins and exit
  help         - Show this help message

Pin mapping:
  p0 = GPIO 4
  p1 = GPIO 17
  v0 = GPIO 27
  v1 = GPIO 22

Exit with Ctrl+C or Ctrl+D
"""
        print(help_text)
    
    def run(self):
        """Main command loop"""
        print("GPIO Controller started")
        print("Type 'help' for available commands")
        
        while self.running:
            try:
                command = input("gpio> ").strip()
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
    
    controller = GPIOController()
    
    try:
        controller.run()
    finally:
        controller.cleanup()
        print("Goodbye!")

if __name__ == "__main__":
    main()