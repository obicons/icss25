#!/bin/bash

set -eou pipefail

# Create a virtual network.
# The network has two subnets:
# - 172.16.0.0/24: Original slave devices
# - 172.16.1.0/24: Proxy interfaces
#
# There will be virtual ethernet devices for the following simulated modbus interfaces:
# Original slaves:
#  - 172.16.0.1: master
#  - 172.16.0.2: p0
#  - 172.16.0.3: p1
#  - 172.16.0.4: v0
#  - 172.16.0.5: v1
#  - 172.16.0.6: f0
#  - 172.16.0.7: f1
#  - 172.16.0.8: d0
#  - 172.16.0.9: d1
#  - 172.16.0.10: d2
#
# Proxy interfaces:
#  - 172.16.1.2: proxy-p0
#  - 172.16.1.3: proxy-p1
#  - 172.16.1.4: proxy-v0
#  - 172.16.1.5: proxy-v1
#  - 172.16.1.8: proxy-d0
#  - 172.16.1.9: proxy-d1
#  - 172.16.1.10: proxy-d2

# Usage: ./init-modbus-network.sh <up|down|status>
# 'up' brings up the network infrastructure.
# 'down' brings it down.
# 'status' shows current state.

BRIDGE_NAME="modbus-br0"
NETWORK="172.16.0.0/16"

# Original interface definitions: name:ip
INTERFACES=(
    "master:172.16.0.1"
    "p0:172.16.0.2"
    "p1:172.16.0.3" 
    "v0:172.16.0.4"
    "v1:172.16.0.5"
    "f0:172.16.0.6"
    "f1:172.16.0.7"
    "d0:172.16.0.8"
    "d1:172.16.0.9"
    "d2:172.16.0.10"
)

# Proxy interface definitions: name:ip
PROXY_INTERFACES=(
    "proxy-p0:172.16.1.2"
    "proxy-p1:172.16.1.3"
    "proxy-v0:172.16.1.4"
    "proxy-v1:172.16.1.5"
    "proxy-d0:172.16.1.8"
    "proxy-d1:172.16.1.9"
    "proxy-d2:172.16.1.10"
)

function create_network() {
    echo "Creating Modbus virtual network with proxy support..."
    
    # Create bridge
    if ! ip link show "$BRIDGE_NAME" &>/dev/null; then
        sudo ip link add name "$BRIDGE_NAME" type bridge
        echo "Created bridge: $BRIDGE_NAME"
    else
        echo "Bridge $BRIDGE_NAME already exists"
    fi
    
    # Bring up the bridge
    sudo ip link set dev "$BRIDGE_NAME" up
    echo "Bridge $BRIDGE_NAME is up"
    
    # Create original slave interfaces and connect them to bridge
    echo ""
    echo "Creating slave interfaces..."
    for interface_def in "${INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        
        interface_name="modbus-${name}"
        
        # Create dummy interface
        if ! ip link show "$interface_name" &>/dev/null; then
            sudo ip link add "$interface_name" type dummy
            echo "Created interface: $interface_name"
        fi
        
        # Assign IP address
        sudo ip addr add "${ip}/16" dev "$interface_name" 2>/dev/null || true
        
        # Bring up the interface
        sudo ip link set dev "$interface_name" up
        
        # Add interface to bridge
        sudo ip link set dev "$interface_name" master "$BRIDGE_NAME"
        
        echo "Configured $interface_name with IP $ip"
    done
    
    # Create proxy interfaces and connect them to bridge
    echo ""
    echo "Creating proxy interfaces..."
    for interface_def in "${PROXY_INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        
        interface_name="modbus-${name}"
        
        # Create dummy interface
        if ! ip link show "$interface_name" &>/dev/null; then
            sudo ip link add "$interface_name" type dummy
            echo "Created interface: $interface_name"
        fi
        
        # Assign IP address
        sudo ip addr add "${ip}/16" dev "$interface_name" 2>/dev/null || true
        
        # Bring up the interface
        sudo ip link set dev "$interface_name" up
        
        # Add interface to bridge
        sudo ip link set dev "$interface_name" master "$BRIDGE_NAME"
        
        echo "Configured $interface_name with IP $ip"
    done
    
    # Configure bridge IP (using .254 for the bridge itself)
    sudo ip addr add 172.16.0.254/16 dev "$BRIDGE_NAME" 2>/dev/null || true
    echo ""
    echo "Bridge configured with IP 172.16.0.254/16"
    
    # Try to add latency using tc with a different approach
    # Apply to the lo interface for local traffic
    if ! tc qdisc show dev lo | grep -q "netem"; then
        echo ""
        echo "Adding latency simulation to loopback interface..."
        latency="4ms"
        jitter="1ms"
        
        # Add latency to loopback interface (affects local traffic)
        sudo tc qdisc add dev lo root handle 1: prio 2>/dev/null || true
        sudo tc qdisc add dev lo parent 1:1 handle 10: netem delay "$latency" "$jitter" 2>/dev/null || true
        sudo tc filter add dev lo parent 1:0 protocol ip pref 1 u32 match ip dst 172.16.0.0/16 flowid 1:1 2>/dev/null || true
        
        echo "Applied ${latency}±${jitter} latency to local traffic in 172.16.0.0/16"
    fi
    
    echo ""
    echo "============================================"
    echo "Modbus virtual network with proxy is up!"
    echo "============================================"
    echo ""
    echo "SLAVE INTERFACES (172.16.0.x):"
    for interface_def in "${INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        printf "  %-10s: %-15s (interface: modbus-%s)\n" "$name" "$ip" "$name"
    done
    echo ""
    echo "PROXY INTERFACES (172.16.1.x):"
    for interface_def in "${PROXY_INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        printf "  %-10s: %-15s (interface: modbus-%s)\n" "$name" "$ip" "$name"
    done
    echo ""
    echo "Latency simulation: 4ms±1ms applied to local traffic"
    echo ""
    echo "You can now bind to any of these IPs directly:"
    echo "  sudo nc -l 172.16.0.2 502    # Listen on slave p0"
    echo "  sudo nc -l 172.16.1.2 502    # Listen on proxy-p0"
    echo "  nc 172.16.0.2 502            # Connect to slave p0"
    echo "  nc 172.16.1.2 502            # Connect to proxy-p0"
}

function destroy_network() {
    echo "Destroying Modbus virtual network..."
    
    # Remove latency rules from lo interface
    sudo tc qdisc del dev lo root 2>/dev/null || true
    echo "Removed latency simulation"
    
    # Remove original interfaces
    for interface_def in "${INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        
        interface_name="modbus-${name}"
        
        if ip link show "$interface_name" &>/dev/null; then
            sudo ip link delete "$interface_name"
            echo "Deleted interface: $interface_name"
        fi
    done
    
    # Remove proxy interfaces
    for interface_def in "${PROXY_INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        
        interface_name="modbus-${name}"
        
        if ip link show "$interface_name" &>/dev/null; then
            sudo ip link delete "$interface_name"
            echo "Deleted interface: $interface_name"
        fi
    done
    
    # Remove bridge
    if ip link show "$BRIDGE_NAME" &>/dev/null; then
        sudo ip link set dev "$BRIDGE_NAME" down
        sudo ip link delete "$BRIDGE_NAME"
        echo "Deleted bridge: $BRIDGE_NAME"
    fi
    
    echo "Modbus virtual network is down!"
}

function show_status() {
    echo "=== Modbus Network Status ==="
    
    if ip link show "$BRIDGE_NAME" &>/dev/null; then
        echo "✓ Bridge $BRIDGE_NAME is up"
        ip addr show "$BRIDGE_NAME" | grep -E "inet|state" | sed 's/^/  /'
    else
        echo "✗ Bridge $BRIDGE_NAME is down"
        return
    fi
    
    echo ""
    echo "SLAVE Interfaces (172.16.0.x):"
    for interface_def in "${INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        interface_name="modbus-${name}"
        
        if ip link show "$interface_name" &>/dev/null; then
            state=$(ip link show "$interface_name" | grep -o 'state [A-Z]*' | cut -d' ' -f2)
            printf "✓ %-20s (%-15s) - %s\n" "$interface_name" "$ip" "$state"
        else
            printf "✗ %-20s (missing)\n" "$interface_name"
        fi
    done
    
    echo ""
    echo "PROXY Interfaces (172.16.1.x):"
    for interface_def in "${PROXY_INTERFACES[@]}"; do
        IFS=':' read -r name ip <<< "$interface_def"
        interface_name="modbus-${name}"
        
        if ip link show "$interface_name" &>/dev/null; then
            state=$(ip link show "$interface_name" | grep -o 'state [A-Z]*' | cut -d' ' -f2)
            printf "✓ %-20s (%-15s) - %s\n" "$interface_name" "$ip" "$state"
        else
            printf "✗ %-20s (missing)\n" "$interface_name"
        fi
    done
    
    echo ""
    echo "Latency simulation:"
    if tc qdisc show dev lo | grep -q "netem"; then
        echo "✓ 4ms±1ms latency applied to lo interface for 172.16.0.0/16"
    else
        echo "✗ No latency simulation active"
    fi
    
    echo ""
    echo "Test connectivity:"
    echo "  ping 172.16.0.2     # Ping slave p0"
    echo "  ping 172.16.1.2     # Ping proxy-p0"
    echo "  nc -l 172.16.0.2 502    # Listen on slave p0"
    echo "  nc -l 172.16.1.2 502    # Listen on proxy-p0"
    echo "  nc 172.16.0.4 502       # Connect to slave v0 on Modbus port"
    echo "  nc 172.16.1.4 502       # Connect to proxy-v0 on Modbus port"
}

# Main script logic
case "${1:-}" in
    up)
        create_network
        ;;
    down)
        destroy_network
        ;;
    status)
        show_status
        ;;
    *)
        echo "Usage: $0 {up|down|status}"
        echo "  up     - Create and configure the virtual Modbus network with proxy support"
        echo "  down   - Destroy the virtual Modbus network" 
        echo "  status - Show current network status"
        exit 1
        ;;
esac
