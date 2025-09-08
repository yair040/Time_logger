#!/bin/bash

#==============================================================================
# TIME_WRITER.SH - WSL Time Logger System - Writer Component
#==============================================================================
# Description: Writes current timestamp to log file every 10 seconds
# Usage: ./time_writer.sh
# Requirements: WSL (Windows Subsystem for Linux), Bash 4.0+
# Log File: ~/time_log.txt
# Author: WSL Time Logger System
# Version: 1.0
#==============================================================================

# Configuration
readonly LOG_FILE="$HOME/time_log.txt"
readonly WRITE_INTERVAL=10
readonly LOCK_FILE="/tmp/time_writer.lock"
readonly SCRIPT_NAME="$(basename "$0")"

# Global variables
SCRIPT_PID=$$
RUNNING=true

#------------------------------------------------------------------------------
# Function: log_message
# Purpose: Log messages to stderr with timestamp
# Parameters: $1 - Message to log
#------------------------------------------------------------------------------
log_message() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $SCRIPT_NAME: $1" >&2
}

#------------------------------------------------------------------------------
# Function: cleanup
# Purpose: Clean up resources and exit gracefully
#------------------------------------------------------------------------------
cleanup() {
    RUNNING=false
    log_message "Received termination signal. Cleaning up..."
    
    # Remove lock file if it exists
    if [[ -f "$LOCK_FILE" ]]; then
        rm -f "$LOCK_FILE" 2>/dev/null
        log_message "Lock file removed"
    fi
    
    log_message "Time writer stopped gracefully"
    exit 0
}

#------------------------------------------------------------------------------
# Function: check_instance
# Purpose: Prevent multiple instances from running
#------------------------------------------------------------------------------
check_instance() {
    if [[ -f "$LOCK_FILE" ]]; then
        local existing_pid
        existing_pid=$(cat "$LOCK_FILE" 2>/dev/null)
        
        # Check if the process is still running
        if kill -0 "$existing_pid" 2>/dev/null; then
            log_message "Another instance is already running (PID: $existing_pid)"
            exit 1
        else
            log_message "Stale lock file found. Removing..."
            rm -f "$LOCK_FILE"
        fi
    fi
    
    # Create lock file with current PID
    echo "$SCRIPT_PID" > "$LOCK_FILE"
    if [[ $? -ne 0 ]]; then
        log_message "Failed to create lock file. Exiting."
        exit 1
    fi
}

#------------------------------------------------------------------------------
# Function: setup_log_file
# Purpose: Create log file if it doesn't exist and set permissions
#------------------------------------------------------------------------------
setup_log_file() {
    local log_dir
    log_dir=$(dirname "$LOG_FILE")
    
    # Create directory if it doesn't exist
    if [[ ! -d "$log_dir" ]]; then
        mkdir -p "$log_dir"
        if [[ $? -ne 0 ]]; then
            log_message "Failed to create log directory: $log_dir"
            exit 1
        fi
    fi
    
    # Create log file if it doesn't exist
    if [[ ! -f "$LOG_FILE" ]]; then
        touch "$LOG_FILE"
        if [[ $? -ne 0 ]]; then
            log_message "Failed to create log file: $LOG_FILE"
            exit 1
        fi
        
        # Set appropriate permissions (644)
        chmod 644 "$LOG_FILE" 2>/dev/null
        log_message "Created log file: $LOG_FILE"
    fi
    
    # Verify write permissions
    if [[ ! -w "$LOG_FILE" ]]; then
        log_message "No write permission for log file: $LOG_FILE"
        exit 1
    fi
}

#------------------------------------------------------------------------------
# Function: validate_environment
# Purpose: Check system requirements and environment
#------------------------------------------------------------------------------
validate_environment() {
    # Check if we're in WSL (optional check)
    if [[ -n "$WSL_DISTRO_NAME" ]] || [[ -n "$WSL_INTEROP" ]]; then
        log_message "Running in WSL environment: $WSL_DISTRO_NAME"
    fi
    
    # Check required commands
    local required_commands=("date" "sleep" "tail")
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            log_message "Required command not found: $cmd"
            exit 1
        fi
    done
}

#------------------------------------------------------------------------------
# Function: write_timestamp
# Purpose: Write timestamp to log file with file locking
#------------------------------------------------------------------------------
write_timestamp() {
    local timestamp
    local temp_file
    local max_retries=3
    local retry_count=0
    
    # Generate timestamp with timezone
    timestamp=$(date '+%Y-%m-%d %H:%M:%S %Z')
    if [[ $? -ne 0 ]]; then
        log_message "Failed to generate timestamp"
        return 1
    fi
    
    # Create temporary file for atomic operation
    temp_file="${LOG_FILE}.tmp.$$"
    
    while [[ $retry_count -lt $max_retries ]]; do
        # Use file locking with flock if available
        if command -v flock >/dev/null 2>&1; then
            (
                flock -x 200
                echo "$timestamp" >> "$LOG_FILE"
            ) 200>"${LOG_FILE}.lock"
            
            local write_result=$?
        else
            # Fallback: atomic write using temporary file
            if cp "$LOG_FILE" "$temp_file" 2>/dev/null; then
                echo "$timestamp" >> "$temp_file"
                mv "$temp_file" "$LOG_FILE"
                local write_result=$?
            else
                # If copy fails, try direct append (risk of corruption)
                echo "$timestamp" >> "$LOG_FILE"
                local write_result=$?
            fi
        fi
        
        if [[ $write_result -eq 0 ]]; then
            echo "$(date '+%H:%M:%S') - Logged: $timestamp"
            return 0
        fi
        
        # Handle write errors
        retry_count=$((retry_count + 1))
        case $write_result in
            28) log_message "Disk full (attempt $retry_count/$max_retries)" ;;
            13) log_message "Permission denied (attempt $retry_count/$max_retries)" ;;
            *)  log_message "Write failed with code $write_result (attempt $retry_count/$max_retries)" ;;
        esac
        
        # Clean up temp file if it exists
        [[ -f "$temp_file" ]] && rm -f "$temp_file" 2>/dev/null
        
        # Wait before retry
        sleep 1
    done
    
    log_message "Failed to write timestamp after $max_retries attempts"
    return 1
}

#------------------------------------------------------------------------------
# Function: main_loop
# Purpose: Main execution loop that runs every 10 seconds
#------------------------------------------------------------------------------
main_loop() {
    log_message "Starting main loop (interval: ${WRITE_INTERVAL}s)"
    
    while [[ "$RUNNING" == "true" ]]; do
        # Write timestamp to log
        if ! write_timestamp; then
            log_message "Timestamp write failed, but continuing operation"
        fi
        
        # Sleep for specified interval
        for ((i=0; i<WRITE_INTERVAL; i++)); do
            if [[ "$RUNNING" != "true" ]]; then
                break
            fi
            sleep 1
        done
    done
}

#------------------------------------------------------------------------------
# Function: main
# Purpose: Main entry point
#------------------------------------------------------------------------------
main() {
    # Set up signal handlers
    trap cleanup SIGINT SIGTERM
    
    # Display startup information
    echo "==============================================="
    echo "WSL Time Logger - Writer Component"
    echo "==============================================="
    echo "Log file: $LOG_FILE"
    echo "Write interval: ${WRITE_INTERVAL} seconds"
    echo "Process ID: $SCRIPT_PID"
    echo "Started at: $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "Press Ctrl+C to stop"
    echo "==============================================="
    
    # Initialize
    validate_environment
    check_instance
    setup_log_file
    
    log_message "Time writer initialized successfully"
    
    # Start main loop
    main_loop
}

# Execute main function
main "$@"