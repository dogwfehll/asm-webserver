
; ### PRODUCTION FEATURES - Logging & Health Check ###

; Open log files
open_log_files:
    push rbp
    mov rbp, rsp
    
%ifdef LINUX
    ; Open error log
    mov rax, SYS_OPEN
    lea rdi, [rel error_log_path]
    mov rsi, O_WRONLY | O_CREAT | O_APPEND
    mov rdx, FILE_MODE
    syscall
    mov [rel error_log_fd], rax
    
    ; Open access log
    mov rax, SYS_OPEN
    lea rdi, [rel access_log_path]
    mov rsi, O_WRONLY | O_CREAT | O_APPEND
    mov rdx, FILE_MODE
    syscall
    mov [rel access_log_fd], rax
%endif
    
    leave
    ret

; Log server startup
log_startup:
    push rbp
    mov rbp, rsp
    
%ifdef LINUX
    ; Write to stdout
    mov rax, SYS_WRITE
    mov rdi, 1
    lea rsi, [rel log_server_start]
    mov rdx, log_server_start_len
    syscall
    
    ; Write to error log
    mov rax, SYS_WRITE
    mov rdi, [rel error_log_fd]
    lea rsi, [rel log_server_start]
    mov rdx, log_server_start_len
    syscall
%endif
    
    leave
    ret

; Send health check response
send_health_response:
    push rbp
    mov rbp, rsp
    push rbx
    
    lea rbx, [rel response_buffer]
    xor rcx, rcx
    
    ; HTTP 200 OK
    lea rsi, [rel http_200]
    mov rdx, http_200_len
    call append_to_buffer
    
    ; Content-Type: application/json
    lea rsi, [rel content_json]
    mov rdx, content_json_len
    call append_to_buffer
    
    ; Content-Length
    lea rsi, [rel content_length]
    mov rdx, content_length_len
    call append_to_buffer
    
    mov rax, json_health_len
    call number_to_string
    call append_to_buffer
    
    lea rsi, [rel header_end]
    mov rdx, header_end_len
    call append_to_buffer
    
    ; End headers
    lea rsi, [rel header_end]
    mov rdx, header_end_len
    call append_to_buffer
    
    ; JSON body
    lea rsi, [rel json_health]
    mov rdx, json_health_len
    call append_to_buffer
    
    ; Send response
    call send_response
    
    pop rbx
    leave
    ret
