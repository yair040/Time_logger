#!/bin/bash

#==============================================================================
# TIME_READER.SH - WSL Time Logger System - Reader Component
#==============================================================================
# Description: Reads and displays the most recent timestamp from log file every 7 seconds
# Usage: ./time_reader.sh
# Requirements: WSL (Windows Subsystem for Linux), Bash 4.0+
# Log File: ~/time_log.txt
# Author: WSL Time Logger System
# Version: 1.0
#==============================================================================

# Configuration
readonly LOG_FILE="$HOME/time_log.txt"
readonly READ_INTERVAL=7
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
    log_message "Time reader stopped gracefully"
    exit 0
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
    local required_commands=("date" "sleep" "tail" "head")
    for cmd in "${required_commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            log_message "Required command not found: $cmd"
            exit 1
        fi
    done
}

#------------------------------------------------------------------------------
# Function: format_display
# Purpose: Format and display timestamp information
# Parameters: $1 - Read timestamp, $2 - Status message
#------------------------------------------------------------------------------
format_display() {
    local read_timestamp="$1"
    local status="$2"
    local current_time
    local display_line
    
    current_time=$(date '+%Y-%m-%d %H:%M:%S %Z')
    
    echo "=========================================="
    echo "Time Reader - $(date '+%H:%M:%S')"
    echo "------------------------------------------"
    echo "Current Time: $current_time"
    
    if [[ -n "$read_timestamp" ]]; then
        echo "Last Logged:  $read_timestamp"
        
        # Calculate time difference if possible
        local current_epoch read_epoch time_diff
        current_epoch=$(date '+%s' 2>/dev/null)
        read_epoch=$(date -d "${read_timestamp% *}" '+%s' 2>/dev/null)
        
        if [[ -n "$current_epoch" ]] && [[ -n "$read_epoch" ]]; then
            time_diff=$((current_epoch - read_epoch))
            echo "Age:          ${time_diff} seconds"
        fi
    else
        echo "Last Logged:  $status"
    fi
    
    echo "=========================================="
    echo
}

#------------------------------------------------------------------------------
# Function: read_latest_timestamp
# Purpose: Read the most recent timestamp from log file
# Returns: 0 on success, 1 on failure
#------------------------------------------------------------------------------
read_latest_timestamp() {
    local latest_timestamp
    local max_retries=3
    local retry_count=0
    
    while [[ $retry_count -lt $max_retries ]]; do
        # Check if log file exists
        if [[ ! -f "$LOG_FILE" ]]; then
            format_display "" "Log file not found - waiting for writer to start"
            return 1
        fi
        
        # Check if log file is readable
        if [[ ! -r "$LOG_FILE" ]]; then
            log_message "No read permission for log file: $LOG_FILE (attempt $((retry_count + 1))/$max_retries)"
            retry_count=$((retry_count + 1))
            sleep 1
            continue
        fi
        
        # Check if log file is empty
        if [[ ! -s "$LOG_FILE" ]]; then
            format_display "" "Log file is empty - waiting for data"
            return 1
        fi
        
        # Read the last line efficiently
        latest_timestamp=$(tail -n 1 "$LOG_FILE" 2>/dev/null)
        local read_result=$?
        
        if [[ $read_result -eq 0 ]] && [[ -n "$latest_timestamp" ]]; then
            # Validate timestamp format (basic check)
            if [[ "$latest_timestamp" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2} ]]; then
                format_display "$latest_timestamp" ""
                return 0
            else
                log_message "Invalid timestamp format: $latest_timestamp"
                format_display "" "Invalid timestamp format detected"
                return 1
            fi
        fi
        
        # Handle read errors
        retry_count=$((retry_count + 1))
        case $read_result in
            1) log_message "File read error (attempt $retry_count/$max_retries)" ;;
            2) log_message "File not found during read (attempt $retry_count/$max_retries)" ;;
            *) log_message "Read failed with code $read_result (attempt $retry_count/$max_retries)" ;;
        esac
        
        # Wait before retry
        sleep 1
    done
    
    format_display "" "Failed to read after $max_retries attempts"
    return 1
}

#------------------------------------------------------------------------------
# Function: monitor_log_file
# Purpose: Monitor for log file changes and provide status updates
#------------------------------------------------------------------------------
monitor_log_file() {
    local last_check_file_exists=false
    local consecutive_failures=0
    local max_consecutive_failures=5
    
    while [[ "$RUNNING" == "true" ]]; do
        local file_exists=false
        
        # Check if file exists
        if [[ -f "$LOG_FILE" ]]; then
            file_exists=true
            
            # Notify if file was just created
            if [[ "$last_check_file_exists" == "false" ]]; then
                log_message "Log file detected: $LOG_FILE"
            fi
        fi
        
        # Read and display timestamp
        if read_latest_timestamp; then
            consecutive_failures=0
        else
            consecutive_failures=$((consecutive_failures + 1))
            
            # Provide additional feedback after multiple failures
            if [[ $consecutive_failures -ge $max_consecutive_failures ]]; then
                if [[ "$file_exists" == "false" ]]; then
                    log_message "Waiting for log file to be created by writer script..."
                else
                    log_message "Multiple read failures - check log file integrity"
                fi
                consecutive_failures=0  # Reset counter to avoid spam
            fi
        fi
        
        last_check_file_exists=$file_exists
        
        # Sleep for specified interval
        for ((i=0; i<READ_INTERVAL; i++)); do
            if [[ "$RUNNING" != "true" ]]; then
                break
            fi
            sleep 1
        done
    done
}

#------------------------------------------------------------------------------
# Function: show_startup_info
# Purpose: Display startup information and configuration
#------------------------------------------------------------------------------
show_startup_info() {
    echo "==============================================="
    echo "WSL Time Logger - Reader Component"
    echo "==============================================="
    echo "Log file: $LOG_FILE"
    echo "Read interval: ${READ_INTERVAL} seconds"
    echo "Process ID: $SCRIPT_PID"
    echo "Started at: $(date '+%Y-%m-%d %H:%M:%S %Z')"
    echo "Press Ctrl+C to stop"
    echo "==============================================="
    echo
    
    # Check initial file status
    if [[ -f "$LOG_FILE" ]]; then
        if [[ -s "$LOG_FILE" ]]; then
            local line_count
            line_count=$(wc -l < "$LOG_FILE" 2>/dev/null || echo "unknown")
            echo "Found existing log file with $line_count entries"
        else
            echo "Found empty log file"
        fi
    else
        echo "Log file not found - will wait for writer to create it"
    fi
    
    echo "Starting monitoring in 3 seconds..."
    sleep 3
    clear
}

#------------------------------------------------------------------------------
# Function: main
# Purpose: Main entry point
#------------------------------------------------------------------------------
main() {
    # Set up signal handlers
    trap cleanup SIGINT SIGTERM
    
    # Display startup information
    show_startup_info
    
    # Initialize
    validate_environment
    log_message "Time reader initialized successfully"
    
    # Start monitoring
    monitor_log_file
}

# Execute main function
main "$@"