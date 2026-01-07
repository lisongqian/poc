#!/bin/bash
# 1. module load doesn't support
systemctl mask systemd-modules-load.service
systemctl mask fwupd-refresh.service
systemctl mask kerneloops.service

# 2. fix rootfs uuid & remove swapfile
cat << EOF > /etc/fstab
# /etc/fstab: static file system information.
#
# Use 'blkid' to print the universally unique identifier for a
# device; this may be used with UUID= as a more robust way to name devices
# that works even if disks are added and removed. See fstab(5).
#
# <file system> <mount point>   <type>  <options>       <dump>  <pass>
# / was on /dev/sda3 during installation
UUID=12ca4052-2e4c-46be-a446-02952bb56f0f /               ext4    errors=remount-ro 0       1
# /boot/efi was on /dev/sda2 during installation
/dev/fd0        /media/floppy0  auto    rw,user,noauto,exec,utf8 0       0
EOF

# 3. create dummy display and vnc server

# OSWorld VNC Setup Script
# Run this script on a fresh Ubuntu system

set -e  # Exit on any error

echo "=== OSWorld VNC Setup Script ==="
echo "Setting up VNC and OSWorld server..."

# Target user configuration
TARGET_USER="user"
TARGET_HOME="/home/user"

# Update system
echo "Updating system packages..."
sudo apt update

# Install required packages
echo "Installing required packages..."
sudo apt install -y \
    x11vnc \
    xserver-xorg-video-dummy \
    python3 \
    python3-pip \
    python3-tk \
    python3-dev \
    gnome-screenshot \
    wmctrl \
    ffmpeg \
    socat \
    xclip \
    git

# Install noVNC
echo "Installing noVNC..."
sudo snap install novnc

# Install dummy video driver (already included above, but ensuring it's there)
echo "Ensuring dummy video driver is installed..."
sudo apt-get install -y xserver-xorg-video-dummy

# Create X11 configuration
echo "Creating X11 configuration..."
sudo tee /etc/X11/xorg.conf > /dev/null << 'EOF'
Section "Device"
    Identifier "DummyDevice"
    Driver "dummy"
    VideoRam 256000
EndSection

Section "Monitor"
    Identifier "DummyMonitor"
    HorizSync 28.0-80.0
    VertRefresh 48.0-75.0
    Modeline "1920x1080" 172.80 1920 2048 2248 2576 1080 1083 1088 1120
EndSection

Section "Screen"
    Identifier "DummyScreen"
    Device "DummyDevice"
    Monitor "DummyMonitor"
    DefaultDepth 24
    SubSection "Display"
        Depth 24
        Modes "1920x1080"
    EndSubSection
EndSection
EOF

# Create x11vnc system service
echo "Creating x11vnc system service..."
sudo tee /etc/systemd/system/x11vnc.service > /dev/null << EOF
[Unit]
Description=X11 VNC Server
After=display-manager.service
Wants=display-manager.service

[Service]
Type=simple
User=${TARGET_USER}
Environment=DISPLAY=:0
Environment=XAUTHORITY=/run/user/1000/gdm/Xauthority
ExecStartPre=/bin/bash -c 'sleep 3 && DISPLAY=:0 xhost +local: && chown ${TARGET_USER}:${TARGET_USER} /tmp/.X11-unix/X0 2>/dev/null || true'
ExecStart=/usr/bin/x11vnc -display :0 -rfbport 5900 -forever -shared -noxdamage -noxfixes -noxrandr
Restart=on-failure
RestartSec=5

[Install]
WantedBy=graphical.target
EOF

# Create noVNC system service
echo "Creating noVNC system service..."
sudo tee /etc/systemd/system/novnc.service > /dev/null << EOF
[Unit]
Description=noVNC Service
After=x11vnc.service network.target
Wants=x11vnc.service

[Service]
Type=simple
User=${TARGET_USER}
Environment=DISPLAY=:0
ExecStart=/snap/bin/novnc --vnc localhost:5900 --listen 5910
Restart=on-failure
RestartSec=5

[Install]
WantedBy=graphical.target
EOF

# Set up OSWorld server directory
echo "Setting up OSWorld server directory..."
mkdir -p /home/user/server

# Enable systemd services
echo "Enabling systemd services..."
sudo systemctl daemon-reload
sudo systemctl enable x11vnc.service
sudo systemctl enable novnc.service

echo "=== Setup Complete ==="
echo "Services will start automatically after reboot."
echo "Or start manually with:"
echo "  sudo systemctl start x11vnc.service"
echo "  sudo systemctl start novnc.service"