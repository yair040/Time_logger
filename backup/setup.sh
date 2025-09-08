#!/bin/bash

#==============================================================================
# SETUP.SH - WSL Time Logger System Setup Script
#==============================================================================
# Description: Sets up the time logger scripts for execution
# Usage: ./setup.sh
#==============================================================================

echo "==============================================="
echo "WSL Time Logger System - Setup"
echo "==============================================="

# Make scripts executable
echo "Setting executable permissions..."
chmod +x time_writer.sh time_reader.sh

if [[ $? -eq 0 ]]; then
    echo "✓ Scripts are now executable"
else
    echo "✗ Failed to set executable permissions"
    exit 1
fi

# Check if we're in WSL
if [[ -n "$WSL_DISTRO_NAME" ]] || [[ -n "$WSL_INTEROP" ]]; then
    echo "✓ Running in WSL environment: ${WSL_DISTRO_NAME:-Unknown}"
else
    echo "⚠ Not detected as WSL environment (should still work)"
fi

# Check required commands
echo "Checking system requirements..."
required_commands=("date" "sleep" "tail" "head" "chmod" "flock")
missing_commands=()

for cmd in "${required_commands[@]}"; do
    if command -v "$cmd" >/dev/null 2>&1; then
        echo "  ✓ $cmd"
    else
        if [[ "$cmd" == "flock" ]]; then
            echo "  ⚠ $cmd (optional - will use fallback method)"
        else
            echo "  ✗ $cmd (required)"
            missing_commands+=("$cmd")
        fi
    fi
done

if [[ ${#missing_commands[@]} -gt 0 ]]; then
    echo "Error: Missing required commands: ${missing_commands[*]}"
    exit 1
fi

echo ""
echo "==============================================="
echo "Setup completed successfully!"
echo "==============================================="
echo ""
echo "To run the scripts:"
echo "  1. Open two WSL terminal windows"
echo "  2. In first terminal: ./time_writer.sh"
echo "  3. In second terminal: ./time_reader.sh"
echo ""
echo "Log file will be created at: ~/time_log.txt"
echo ""
echo "To stop scripts: Press Ctrl+C in each terminal"
echo "==============================================="

# Create README.md file
echo "Creating README.md..."
cat > README.md << 'EOF'
# WSL Time Logger System

A dual-script time logging system designed for Windows Subsystem for Linux (WSL).

## Overview

This system consists of two independent Bash scripts that demonstrate inter-process communication through file-based logging:

- **time_writer.sh** - Writes current timestamp to log file every 10 seconds
- **time_reader.sh** - Reads and displays the most recent timestamp every 7 seconds

## Requirements

- Windows Subsystem for Linux (WSL)
- Bash 4.0 or higher
- Standard Linux utilities: `date`, `sleep`, `tail`, `head`, `chmod`
- Optional: `flock` for enhanced file locking

## Installation

1. Save the three scripts: `time_writer.sh`, `time_reader.sh`, and `setup.sh`
2. Run the setup script:
   ```bash
   chmod +x setup.sh
   ./setup.sh
   ```

## Usage

### Running the Scripts

1. Open two WSL terminal windows
2. In the first terminal, start the writer:
   ```bash
   ./time_writer.sh
   ```
3. In the second terminal, start the reader:
   ```bash
   ./time_reader.sh
   ```

### Expected Output

**Writer Terminal:**
```
===============================================
WSL Time Logger - Writer Component
===============================================
Log file: /home/user/time_log.txt
Write interval: 10 seconds
Process ID: 1234
Started at: 2025-09-07 10:30:00 UTC
Press Ctrl+C to stop
===============================================
10:30:10 - Logged: 2025-09-07 10:30:10 UTC
10:30:20 - Logged: 2025-09-07 10:30:20 UTC
```

**Reader Terminal:**
```
==========================================
Time Reader - 10:30:15
------------------------------------------
Current Time: 2025-09-07 10:30:15 UTC
Last Logged:  2025-09-07 10:30:10 UTC
Age:          5 seconds
==========================================
```

## Features

### Time Writer (time_writer.sh)
- ✅ Writes timestamps every 10 seconds
- ✅ Creates log file if it doesn't exist
- ✅ File locking to prevent corruption
- ✅ Graceful signal handling (Ctrl+C)
- ✅ Error recovery and retry logic
- ✅ Instance checking (prevents multiple writers)
- ✅ Detailed logging and user feedback

### Time Reader (time_reader.sh)
- ✅ Reads latest timestamp every 7 seconds
- ✅ Handles missing or empty log files
- ✅ Clear, formatted output with time comparison
- ✅ Graceful signal handling (Ctrl+C)
- ✅ Error recovery for temporary failures
- ✅ Real-time status updates

## Troubleshooting

### Common Issues

**"Permission denied" errors:**
```bash
chmod +x time_writer.sh time_reader.sh
```

**"Lock file exists" error:**
- Another writer instance is running, or
- Stale lock file exists at `/tmp/time_writer.lock`
- Solution: Stop other instances or remove lock file

**Log file not found:**
- Start the writer script first
- Check home directory permissions
- Verify WSL file system access

## File Structure

```
├── time_writer.sh      # Main writer script
├── time_reader.sh      # Main reader script
├── setup.sh           # Setup and installation script
├── README.md          # This documentation
└── ~/time_log.txt     # Generated log file (created at runtime)
```

## Testing

### Quick Test
Run both scripts for 2 minutes to verify basic functionality:
1. Start writer script
2. Wait 15 seconds for initial log entries
3. Start reader script
4. Observe synchronized operation
5. Stop with Ctrl+C

EOF

echo "✓ README.md created successfully!"

echo ""
echo "All files are ready! You can now run the time logger system."