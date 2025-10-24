#!/bin/bash

set -eou pipefail

# Device mappings
# GPIO devices: device:ip:gpio_pin
GPIO_DEVICES=(
    "p0:172.16.0.2:4"
    "p1:172.16.0.3:17"
    "v0:172.16.0.4:27"
    "v1:172.16.0.5:22"
)

# Ultrasonic devices: device:ip:trigger_gpio:echo_gpio
ULTRASONIC_DEVICES=(
    "d0:172.16.0.8:14:15"
    "d1:172.16.0.9:11:0"
    "d2:172.16.0.10:10:9"
)

# Proxy mappings: device:proxy_ip:slave_ip
PROXY_MAPPINGS=(
    "proxy-p0:172.16.1.2:172.16.0.2"
    "proxy-p1:172.16.1.3:172.16.0.3"
    "proxy-v0:172.16.1.4:172.16.0.4"
    "proxy-v1:172.16.1.5:172.16.0.5"
    "proxy-d0:172.16.1.8:172.16.0.8"
    "proxy-d1:172.16.1.9:172.16.0.9"
    "proxy-d2:172.16.1.10:172.16.0.10"
)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GPIO_SLAVE_SCRIPT="$SCRIPT_DIR/modbus-gpio-slave.py"
ULTRASONIC_SLAVE_SCRIPT="$SCRIPT_DIR/distance-slave.py"
#PROXY_SCRIPT="$SCRIPT_DIR/modbus-proxy.py"
PROXY_SCRIPT="$SCRIPT_DIR/modbus-proxy-check.py"
VENV_PYTHON="$SCRIPT_DIR/.venv/bin/python"
LOG_DIR="$SCRIPT_DIR/logs"

# Check if slave scripts exist
if [[ ! -f "$GPIO_SLAVE_SCRIPT" ]]; then
    echo "Error: modbus-gpio-slave.py not found at $GPIO_SLAVE_SCRIPT"
    exit 1
fi

if [[ ! -f "$ULTRASONIC_SLAVE_SCRIPT" ]]; then
    echo "Error: distance-slave.py not found at $ULTRASONIC_SLAVE_SCRIPT"
    exit 1
fi

if [[ ! -f "$PROXY_SCRIPT" ]]; then
    echo "Warning: modbus-proxy.py not found at $PROXY_SCRIPT"
    echo "Proxy functionality will be disabled"
    PROXY_ENABLED=false
else
    PROXY_ENABLED=true
fi

# Check if virtual environment exists
if [[ ! -f "$VENV_PYTHON" ]]; then
    echo "Error: Virtual environment not found at $VENV_PYTHON"
    echo "Using system python3 instead..."
    VENV_PYTHON="python3"
fi

# Create logs directory
mkdir -p "$LOG_DIR"

function start_slaves() {
    echo "Starting Modbus slaves..."
    
    # Start GPIO slaves
    echo "Starting GPIO slaves..."
    for device_def in "${GPIO_DEVICES[@]}"; do
        IFS=':' read -r device ip gpio <<< "$device_def"
        
        log_file="$LOG_DIR/modbus-$device.log"
        pid_file="$LOG_DIR/modbus-$device.pid"
        
        echo "Starting $device (GPIO $gpio) on $ip:502..."
        
        # Start the slave in background
        sudo "$VENV_PYTHON" "$GPIO_SLAVE_SCRIPT" "$gpio" \
            --host "$ip" \
            --port 502 \
            > "$log_file" 2>&1 &
        
        # Save PID
        echo $! > "$pid_file"
        
        echo "  Started $device with PID $(cat "$pid_file")"
        echo "  Logs: $log_file"
        
        # Small delay to avoid startup conflicts
        sleep 0.5
    done
    
    # Start Ultrasonic slaves
    echo ""
    echo "Starting Ultrasonic sensor slaves..."
    for device_def in "${ULTRASONIC_DEVICES[@]}"; do
        IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
        
        log_file="$LOG_DIR/modbus-$device.log"
        pid_file="$LOG_DIR/modbus-$device.pid"
        
        echo "Starting $device (Trigger GPIO $trigger_gpio, Echo GPIO $echo_gpio) on $ip:502..."
        
        # Start the slave in background
        sudo "$VENV_PYTHON" "$ULTRASONIC_SLAVE_SCRIPT" \
            --addr "$ip:502" \
            --trigger "$trigger_gpio" \
            --echo "$echo_gpio" \
            > "$log_file" 2>&1 &
        
        # Save PID
        echo $! > "$pid_file"
        
        echo "  Started $device with PID $(cat "$pid_file")"
        echo "  Logs: $log_file"
        
        # Small delay to avoid startup conflicts
        sleep 0.5
    done
    
    echo ""
    echo "All Modbus slaves started successfully!"
}

function start_proxy() {
    if [[ "$PROXY_ENABLED" != "true" ]]; then
        echo "Proxy script not found, skipping proxy startup"
        return 1
    fi
    
    echo ""
    echo "Starting Modbus proxy server..."
    
    log_file="$LOG_DIR/modbus-proxy.log"
    pid_file="$LOG_DIR/modbus-proxy.pid"
    
    # Check if proxy is already running
    if [[ -f "$pid_file" ]]; then
        pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            echo "Proxy is already running with PID $pid"
            return 0
        else
            rm -f "$pid_file"
        fi
    fi
    
    # Start the proxy in background
    sudo "$VENV_PYTHON" "$PROXY_SCRIPT" > "$log_file" 2>&1 &
    
    # Save PID
    echo $! > "$pid_file"
    
    echo "  Started proxy with PID $(cat "$pid_file")"
    echo "  Logs: $log_file"
    
    # Wait a moment for proxy to initialize
    sleep 2
    
    # Check if proxy started successfully
    pid=$(cat "$pid_file")
    if kill -0 "$pid" 2>/dev/null; then
        echo "  Proxy started successfully!"
        echo ""
        echo "Proxy mappings:"
        for mapping in "${PROXY_MAPPINGS[@]}"; do
            IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
            echo "  $proxy_ip → $slave_ip"
        done
    else
        echo "  ERROR: Proxy failed to start!"
        echo "  Check logs at: $log_file"
        return 1
    fi
}

function stop_slaves() {
    echo "Stopping Modbus slaves..."
    
    # Stop all devices (both GPIO and Ultrasonic)
    for device_def in "${GPIO_DEVICES[@]}" "${ULTRASONIC_DEVICES[@]}"; do
        # Extract just the device name (first field)
        device=$(echo "$device_def" | cut -d: -f1)
        
        pid_file="$LOG_DIR/modbus-$device.pid"
        
        if [[ -f "$pid_file" ]]; then
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "Stopping $device (PID $pid)..."
                sudo kill "$pid"
                rm -f "$pid_file"
            else
                echo "$device was not running (stale PID file)"
                rm -f "$pid_file"
            fi
        else
            echo "$device PID file not found"
        fi
    done
    
    echo "All slaves stopped."
}

function stop_proxy() {
    echo "Stopping Modbus proxy..."
    
    pid_file="$LOG_DIR/modbus-proxy.pid"
    
    if [[ -f "$pid_file" ]]; then
        pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            echo "Stopping proxy (PID $pid)..."
            sudo kill "$pid"
            rm -f "$pid_file"
            echo "Proxy stopped."
        else
            echo "Proxy was not running (stale PID file)"
            rm -f "$pid_file"
        fi
    else
        echo "Proxy PID file not found"
    fi
}

function status_slaves() {
    echo "Modbus slaves status:"
    echo ""
    
    # Status for GPIO devices
    echo "=== GPIO Devices ==="
    for device_def in "${GPIO_DEVICES[@]}"; do
        IFS=':' read -r device ip gpio <<< "$device_def"
        
        pid_file="$LOG_DIR/modbus-$device.pid"
        log_file="$LOG_DIR/modbus-$device.log"
        
        if [[ -f "$pid_file" ]]; then
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "✓ $device: RUNNING (PID $pid) on $ip:502 (GPIO $gpio)"
                
                # Show last log entry
                if [[ -f "$log_file" ]]; then
                    echo "  Last log entry:"
                    tail -n 1 "$log_file" | sed 's/^/    /'
                fi
            else
                echo "✗ $device: STOPPED (stale PID file)"
                rm -f "$pid_file"
            fi
        else
            echo "✗ $device: STOPPED"
        fi
    done
    
    echo ""
    echo "=== Ultrasonic Devices ==="
    for device_def in "${ULTRASONIC_DEVICES[@]}"; do
        IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
        
        pid_file="$LOG_DIR/modbus-$device.pid"
        log_file="$LOG_DIR/modbus-$device.log"
        
        if [[ -f "$pid_file" ]]; then
            pid=$(cat "$pid_file")
            if kill -0 "$pid" 2>/dev/null; then
                echo "✓ $device: RUNNING (PID $pid) on $ip:502"
                echo "  GPIO Configuration: Trigger=$trigger_gpio, Echo=$echo_gpio"
                
                # Show last few log lines
                if [[ -f "$log_file" ]]; then
                    echo "  Last log entries:"
                    tail -n 3 "$log_file" | sed 's/^/    /'
                fi
            else
                echo "✗ $device: STOPPED (stale PID file)"
                rm -f "$pid_file"
            fi
        else
            echo "✗ $device: STOPPED"
        fi
    done
    echo ""
}

function status_proxy() {
    echo "=== Proxy Server ==="
    
    if [[ "$PROXY_ENABLED" != "true" ]]; then
        echo "✗ Proxy: DISABLED (script not found)"
        return
    fi
    
    pid_file="$LOG_DIR/modbus-proxy.pid"
    log_file="$LOG_DIR/modbus-proxy.log"
    
    if [[ -f "$pid_file" ]]; then
        pid=$(cat "$pid_file")
        if kill -0 "$pid" 2>/dev/null; then
            echo "✓ Proxy: RUNNING (PID $pid)"
            echo "  Proxy mappings:"
            for mapping in "${PROXY_MAPPINGS[@]}"; do
                IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
                echo "    $proxy_ip → $slave_ip"
            done
            
            # Show last few log lines
            if [[ -f "$log_file" ]]; then
                echo "  Last log entries:"
                tail -n 3 "$log_file" | sed 's/^/    /'
            fi
        else
            echo "✗ Proxy: STOPPED (stale PID file)"
            rm -f "$pid_file"
        fi
    else
        echo "✗ Proxy: STOPPED"
    fi
    echo ""
}

function test_slaves() {
    echo "Testing Modbus slave connectivity..."
    echo ""
    
    # Test GPIO devices
    echo "=== GPIO Devices ==="
    for device_def in "${GPIO_DEVICES[@]}"; do
        IFS=':' read -r device ip gpio <<< "$device_def"
        
        echo -n "Testing $device ($ip:502)... "
        
        # Test basic TCP connectivity
        if timeout 2 nc -z "$ip" 502 2>/dev/null; then
            echo "✓ RESPONDING"
        else
            echo "✗ NO RESPONSE"
        fi
    done
    
    echo ""
    echo "=== Ultrasonic Devices ==="
    for device_def in "${ULTRASONIC_DEVICES[@]}"; do
        IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
        
        echo -n "Testing $device ($ip:502)... "
        
        # Test basic TCP connectivity
        if timeout 2 nc -z "$ip" 502 2>/dev/null; then
            echo "✓ RESPONDING"
            
            # Try to read registers if modpoll is available
            if command -v modpoll &> /dev/null; then
                echo "  Reading input registers:"
                modpoll -1 -t 3 -r 30001 -c 2 "$ip" 2>/dev/null | grep -E "^\[" | sed 's/^/    /'
            fi
        else
            echo "✗ NO RESPONSE"
        fi
    done
    
    # Test proxy endpoints if enabled
    if [[ "$PROXY_ENABLED" == "true" ]]; then
        echo ""
        echo "=== Proxy Endpoints ==="
        for mapping in "${PROXY_MAPPINGS[@]}"; do
            IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
            
            echo -n "Testing $name ($proxy_ip:502)... "
            
            # Test basic TCP connectivity
            if timeout 2 nc -z "$proxy_ip" 502 2>/dev/null; then
                echo "✓ RESPONDING"
            else
                echo "✗ NO RESPONSE"
            fi
        done
    fi
}

function show_logs() {
    device="${1:-}"
    
    if [[ -z "$device" ]]; then
        echo "Available log files:"
        for device_def in "${GPIO_DEVICES[@]}" "${ULTRASONIC_DEVICES[@]}"; do
            dev=$(echo "$device_def" | cut -d: -f1)
            log_file="$LOG_DIR/modbus-$dev.log"
            if [[ -f "$log_file" ]]; then
                echo "  $dev: $log_file"
            fi
        done
        
        # Add proxy log if available
        if [[ -f "$LOG_DIR/modbus-proxy.log" ]]; then
            echo "  proxy: $LOG_DIR/modbus-proxy.log"
        fi
        
        echo ""
        echo "Usage: $0 logs <device>"
        echo "Example: $0 logs v0"
        echo "Example: $0 logs d0"
        echo "Example: $0 logs proxy"
        return
    fi
    
    if [[ "$device" == "proxy" ]]; then
        log_file="$LOG_DIR/modbus-proxy.log"
    else
        log_file="$LOG_DIR/modbus-$device.log"
    fi
    
    if [[ -f "$log_file" ]]; then
        echo "=== Logs for $device ==="
        tail -f "$log_file"
    else
        echo "Log file not found: $log_file"
    fi
}

function read_values() {
    echo "Reading current values from Modbus slaves..."
    echo ""
    
    # Check if modpoll is available
    if ! command -v modpoll &> /dev/null; then
        echo "Error: modpoll not installed. Install with: sudo apt-get install modpoll"
        exit 1
    fi
    
    # Read from Ultrasonic devices only (GPIO devices don't have input registers)
    echo "=== Ultrasonic Sensor Readings ==="
    for device_def in "${ULTRASONIC_DEVICES[@]}"; do
        IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
        
        echo "$device ($ip:502):"
        
        # Read input registers (30001-30002)
        result=$(modpoll -1 -t 3 -r 30001 -c 2 "$ip" 2>/dev/null | grep -E "^\[" || echo "Failed")
        
        if [[ "$result" != "Failed" ]]; then
            cycle=$(echo "$result" | awk 'NR==1 {print $2}')
            volume=$(echo "$result" | awk 'NR==2 {print $2}')
            
            echo "  Measurement Cycle: ${cycle} ms"
            echo "  Volume: ${volume} ml"
            
            # Calculate percentage full
            max_volume=296  # ~296ml for 10oz
            if [[ "$volume" =~ ^[0-9]+$ ]]; then
                percent=$((volume * 100 / max_volume))
                echo "  Container: ${percent}% full"
            fi
        else
            echo "  ✗ Failed to read registers"
        fi
        echo ""
    done
    
    # Test reading through proxy if enabled
    if [[ "$PROXY_ENABLED" == "true" ]]; then
        echo "=== Readings via Proxy ==="
        for mapping in "${PROXY_MAPPINGS[@]}"; do
            IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
            
            # Only test ultrasonic proxy endpoints
            if [[ "$name" == proxy-d* ]]; then
                echo "$name ($proxy_ip:502 → $slave_ip:502):"
                
                # Read input registers through proxy
                result=$(modpoll -1 -t 3 -r 30001 -c 2 "$proxy_ip" 2>/dev/null | grep -E "^\[" || echo "Failed")
                
                if [[ "$result" != "Failed" ]]; then
                    cycle=$(echo "$result" | awk 'NR==1 {print $2}')
                    volume=$(echo "$result" | awk 'NR==2 {print $2}')
                    
                    echo "  Measurement Cycle: ${cycle} ms"
                    echo "  Volume: ${volume} ml"
                else
                    echo "  ✗ Failed to read registers through proxy"
                fi
                echo ""
            fi
        done
    fi
}

function start_all() {
    echo "Starting all Modbus components..."
    echo "========================================"
    
    # Start slaves first
    start_slaves
    
    # Start proxy if available
    if [[ "$PROXY_ENABLED" == "true" ]]; then
        start_proxy
    fi
    
    echo ""
    echo "========================================"
    echo "All components started!"
    echo ""
    echo "Direct slave addresses (172.16.0.x):"
    for device_def in "${GPIO_DEVICES[@]}"; do
        IFS=':' read -r device ip gpio <<< "$device_def"
        echo "  $device: $ip:502 (GPIO $gpio, coil address 1)"
    done
    for device_def in "${ULTRASONIC_DEVICES[@]}"; do
        IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
        echo "  $device: $ip:502 (Ultrasonic sensor)"
    done
    
    if [[ "$PROXY_ENABLED" == "true" ]]; then
        echo ""
        echo "Proxy addresses (172.16.1.x):"
        for mapping in "${PROXY_MAPPINGS[@]}"; do
            IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
            echo "  $proxy_ip → $slave_ip"
        done
        echo ""
        echo "Master at 172.16.0.1 can connect to proxy addresses!"
    fi
    
    echo ""
    echo "To stop all: $0 stop"
    echo "To check status: $0 status"
}

function stop_all() {
    echo "Stopping all Modbus components..."
    stop_proxy
    stop_slaves
    echo "All components stopped."
}

function status_all() {
    status_slaves
    status_proxy
}

# Main script logic
case "${1:-}" in
    start)
        start_all
        ;;
    stop)
        stop_all
        ;;
    restart)
        stop_all
        sleep 2
        start_all
        ;;
    status)
        status_all
        ;;
    start-slaves)
        start_slaves
        ;;
    stop-slaves)
        stop_slaves
        ;;
    start-proxy)
        start_proxy
        ;;
    stop-proxy)
        stop_proxy
        ;;
    test)
        test_slaves
        ;;
    read)
        read_values
        ;;
    logs)
        show_logs "${2:-}"
        ;;
    *)
        echo "Usage: $0 {start|stop|restart|status|test|read|logs [device]}"
        echo ""
        echo "Main commands:"
        echo "  start        - Start all components (slaves + proxy)"
        echo "  stop         - Stop all components"
        echo "  restart      - Stop and start all components"
        echo "  status       - Show status of all components"
        echo "  test         - Test connectivity to all endpoints"
        echo "  read         - Read current values from sensors"
        echo "  logs [dev]   - Show available logs or tail specific device"
        echo ""
        echo "Individual control:"
        echo "  start-slaves - Start only slave devices"
        echo "  stop-slaves  - Stop only slave devices"
        echo "  start-proxy  - Start only proxy server"
        echo "  stop-proxy   - Stop only proxy server"
        echo ""
        echo "GPIO Device mapping (slaves):"
        for device_def in "${GPIO_DEVICES[@]}"; do
            IFS=':' read -r device ip gpio <<< "$device_def"
            echo "  $device: $ip:502 (GPIO $gpio)"
        done
        echo ""
        echo "Ultrasonic Device mapping (slaves):"
        for device_def in "${ULTRASONIC_DEVICES[@]}"; do
            IFS=':' read -r device ip trigger_gpio echo_gpio <<< "$device_def"
            echo "  $device: $ip:502 (Trigger: $trigger_gpio, Echo: $echo_gpio)"
        done
        
        if [[ "$PROXY_ENABLED" == "true" ]]; then
            echo ""
            echo "Proxy mappings:"
            for mapping in "${PROXY_MAPPINGS[@]}"; do
                IFS=':' read -r name proxy_ip slave_ip <<< "$mapping"
                echo "  $proxy_ip → $slave_ip"
            done
        fi
        exit 1
        ;;
esac
