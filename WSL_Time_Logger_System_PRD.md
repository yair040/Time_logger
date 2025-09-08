# WSL Time Logger System - Product Requirements Document

## 1. Executive Summary

This document outlines the requirements for developing a dual-script time logging system that operates on Windows Subsystem for Linux (WSL). The system consists of two independent Bash scripts: a time writer that logs timestamps to a file every 10 seconds, and a time reader that displays the most recent timestamp every 7 seconds.

## 2. Project Overview

### 2.1 Purpose
Create a simple, reliable inter-process communication system using file-based logging to demonstrate concurrent process coordination in a Linux environment running on WSL.

### 2.2 Scope
- Two independent Bash scripts
- File-based data exchange mechanism
- Concurrent execution on the same WSL instance
- Real-time timestamp logging and reading operations

## 3. Functional Requirements

### 3.1 Time Writer Script (time_writer.sh)

#### 3.1.1 Core Functionality
- **FR-001**: Write current timestamp to a designated log file every 10 seconds
- **FR-002**: Create log file if it doesn't exist
- **FR-003**: Append timestamps (not overwrite) to maintain history
- **FR-004**: Handle file locking to prevent corruption during concurrent access
- **FR-005**: Continue running indefinitely until manually terminated
- **FR-006**: Display confirmation messages to console for monitoring

#### 3.1.2 Timestamp Format
- **FR-007**: Use standard format: `YYYY-MM-DD HH:MM:SS`
- **FR-008**: Include timezone information for clarity
- **FR-009**: Each log entry should be on a new line

#### 3.1.3 Error Handling
- **FR-010**: Handle file permission errors gracefully
- **FR-011**: Recover from temporary file access issues
- **FR-012**: Log errors to stderr while continuing operation

### 3.2 Time Reader Script (time_reader.sh)

#### 3.2.1 Core Functionality
- **FR-013**: Read the most recent timestamp from the log file every 7 seconds
- **FR-014**: Display the timestamp to stdout with clear formatting
- **FR-015**: Handle cases where log file doesn't exist or is empty
- **FR-016**: Continue running indefinitely until manually terminated
- **FR-017**: Provide user-friendly status messages

#### 3.2.2 Display Requirements
- **FR-018**: Clear, readable output format
- **FR-019**: Include current time when displaying read timestamp for comparison
- **FR-020**: Show "waiting for data" message when log file is unavailable

#### 3.2.3 Error Handling
- **FR-021**: Handle file not found scenarios gracefully
- **FR-022**: Manage file access permission issues
- **FR-023**: Continue operation even if temporary read failures occur

## 4. Technical Requirements

### 4.1 Environment
- **TR-001**: Compatible with WSL (Windows Subsystem for Linux)
- **TR-002**: Written in Bash (version 4.0 or higher)
- **TR-003**: Use standard Linux utilities (date, tail, sleep, etc.)
- **TR-004**: No external dependencies beyond standard Linux tools

### 4.2 File Management
- **TR-005**: Log file location: `~/time_log.txt` (user home directory)
- **TR-006**: Use atomic write operations where possible
- **TR-007**: Implement basic file locking mechanism
- **TR-008**: File should be human-readable plain text

### 4.3 Performance
- **TR-009**: Minimal system resource usage
- **TR-010**: Efficient file I/O operations
- **TR-011**: No memory leaks during extended operation
- **TR-012**: Handle log file growth (consider rotation if needed)

### 4.4 Timing Requirements
- **TR-013**: Writer interval: 10 seconds (±0.5 seconds tolerance)
- **TR-014**: Reader interval: 7 seconds (±0.5 seconds tolerance)
- **TR-015**: Use `sleep` command for timing control

## 5. User Experience Requirements

### 5.1 Startup
- **UX-001**: Scripts should start immediately when executed
- **UX-002**: Display startup confirmation messages
- **UX-003**: Show current configuration (intervals, file location)

### 5.2 Runtime Feedback
- **UX-004**: Writer should show timestamp when writing to log
- **UX-005**: Reader should show both current time and read timestamp
- **UX-006**: Clear indication of script activity
- **UX-007**: Error messages should be informative and actionable

### 5.3 Termination
- **UX-008**: Scripts should handle Ctrl+C gracefully
- **UX-009**: Display cleanup/shutdown messages
- **UX-010**: No orphaned processes after termination

## 6. Security & Safety Requirements

### 6.1 File Security
- **SS-001**: Log file should have appropriate permissions (644)
- **SS-002**: Scripts should run with user privileges (no root required)
- **SS-003**: Validate file paths to prevent directory traversal

### 6.2 Process Safety
- **SS-004**: Handle signal interrupts properly (SIGINT, SIGTERM)
- **SS-005**: Prevent multiple instances from corrupting the log file
- **SS-006**: Graceful degradation if file system is full

## 7. Testing Requirements

### 7.1 Unit Testing
- **TS-001**: Test individual functions in isolation
- **TS-002**: Verify timestamp format accuracy
- **TS-003**: Test file creation and writing operations
- **TS-004**: Test file reading and parsing operations

### 7.2 Integration Testing
- **TS-005**: Run both scripts simultaneously for extended periods
- **TS-006**: Test behavior under various file system conditions
- **TS-007**: Verify timing accuracy over multiple cycles
- **TS-008**: Test graceful termination scenarios

### 7.3 Edge Case Testing
- **TS-009**: Test behavior when log file is deleted during operation
- **TS-010**: Test with insufficient disk space
- **TS-011**: Test with file permission changes during runtime
- **TS-012**: Test system time changes impact

## 8. Deployment Requirements

### 8.1 Installation
- **DP-001**: Provide simple setup instructions
- **DP-002**: Scripts should be executable (`chmod +x`)
- **DP-003**: No complex installation procedures required

### 8.2 Configuration
- **DP-004**: Hardcoded intervals (10s and 7s) as specified
- **DP-005**: Fixed log file location for simplicity
- **DP-006**: Minimal configuration required

### 8.3 Documentation
- **DP-007**: Include usage examples in script comments
- **DP-008**: Provide README with execution instructions
- **DP-009**: Document expected behavior and limitations

## 9. Success Criteria

### 9.1 Functional Success
- Both scripts run concurrently without conflicts
- Timestamps are written every 10 seconds consistently
- Most recent timestamp is read and displayed every 7 seconds
- System operates reliably for extended periods (hours)

### 9.2 Quality Success
- Clean, readable, and maintainable code
- Comprehensive error handling
- User-friendly output and messaging
- Proper resource cleanup on termination

## 10. Deliverables

1. **time_writer.sh** - Bash script for writing timestamps
2. **time_reader.sh** - Bash script for reading and displaying timestamps
3. **README.md** - Setup and usage instructions
4. **Test scenarios** - Basic testing procedures

## 11. Timeline & Milestones

- **Phase 1**: Core script development (2 hours)
- **Phase 2**: Error handling and edge cases (1 hour)
- **Phase 3**: Testing and refinement (1 hour)
- **Phase 4**: Documentation and delivery (30 minutes)

**Total Estimated Time**: 4.5 hours

## 12. Risk Assessment

### 12.1 Technical Risks
- **Risk**: File corruption due to concurrent access
- **Mitigation**: Implement basic file locking mechanism

- **Risk**: System resource exhaustion over time
- **Mitigation**: Efficient file operations and optional log rotation

### 12.2 Environmental Risks
- **Risk**: WSL-specific compatibility issues
- **Mitigation**: Use standard POSIX-compliant commands only

- **Risk**: File system permission issues
- **Mitigation**: Comprehensive error handling and user guidance

---

**Document Version**: 1.0  
**Last Updated**: September 7, 2025  
**Prepared By**: AI Assistant  
**Status**: Ready for Development