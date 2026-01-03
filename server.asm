; Simple Cross-Platform Web Server in x86-64 Assembly
; Supports both Windows and Linux
; Build: nasm -f elf64 server.asm -o server.o (Linux)
;        nasm -f win64 server.asm -o server.o (Windows)

BITS 64

%ifdef LINUX
    ; Linux system call numbers
    SYS_READ        equ 0
    SYS_WRITE       equ 1
    SYS_OPEN        equ 2
    SYS_CLOSE       equ 3
    SYS_SOCKET      equ 41
    SYS_ACCEPT      equ 43
    SYS_BIND        equ 49
    SYS_LISTEN      equ 50
    SYS_EXIT        equ 60
    SYS_TIME        equ 201
    
    ; File open flags
    O_WRONLY        equ 1
    O_CREAT         equ 64
    O_APPEND        equ 1024
    FILE_MODE       equ 0666o
    
    ; Socket constants
    AF_INET         equ 2
    SOCK_STREAM     equ 1
    IPPROTO_TCP     equ 6
    SOL_SOCKET      equ 1
    SO_REUSEADDR    equ 2
    INADDR_ANY      equ 0
%endif

%ifdef WINDOWS
    ; Windows will use external declarations
    extern WSAStartup
    extern socket
    extern bind
    extern listen
    extern accept
    extern recv
    extern send
    extern closesocket
    extern WSACleanup
    extern ExitProcess
    extern GetSystemTimeAsFileTime
    
    ; Socket constants for Windows
    AF_INET         equ 2
    SOCK_STREAM     equ 1
    IPPROTO_TCP     equ 6
%endif

section .data
    PORT            equ 8080
    BACKLOG         equ 5
    BUFFER_SIZE     equ 4096
    
    ; Server messages
    server_start    db 'Server starting on port 8080...', 10, 0
    server_start_len equ $ - server_start
    
    ; HTTP responses
    http_200        db 'HTTP/1.1 200 OK', 13, 10
    http_200_len    equ $ - http_200
    
    http_404        db 'HTTP/1.1 404 Not Found', 13, 10
    http_404_len    equ $ - http_404
    
    content_html    db 'Content-Type: text/html', 13, 10
    content_html_len equ $ - content_html
    
    content_json    db 'Content-Type: application/json', 13, 10
    content_json_len equ $ - content_json
    
    content_length  db 'Content-Length: '
    content_length_len equ $ - content_length
    
    header_end      db 13, 10
    header_end_len  equ $ - header_end
    
    ; HTML page for root endpoint
    html_body       db '<!DOCTYPE html><html><head><title>ASM Server</title></head>'
                    db '<body><h1>Welcome to Assembly Web Server!</h1>'
                    db '<p>This server is written in x86-64 assembly.</p>'
                    db '<p>Try these endpoints:</p><ul>'
                    db '<li><a href="/api/status">/api/status</a></li>'
                    db '<li><a href="/api/time">/api/time</a></li>'
                    db '</ul></body></html>'
    html_body_len   equ $ - html_body
    
    ; JSON responses
    json_status     db '{"status":"ok","server":"asm-server","version":"1.0"}'
    json_status_len equ $ - json_status
    
    json_time_pre   db '{"timestamp":'
    json_time_pre_len equ $ - json_time_pre
    
    json_time_post  db '}'
    json_time_post_len equ $ - json_time_post
    
    json_404        db '{"error":"Not Found"}'
    json_404_len    equ $ - json_404
    
    json_health     db '{"status":"healthy","server":"asm-server","version":"1.0"}'
    json_health_len equ $ - json_health
    
    ; Request paths to match
    path_root       db 'GET / HTTP'
    path_root_len   equ $ - path_root
    
    path_status     db 'GET /api/status HTTP'
    path_status_len equ $ - path_status
    
    path_time       db 'GET /api/time HTTP'
    path_time_len   equ $ - path_time
    
    path_health     db 'GET /health HTTP'
    path_health_len equ $ - path_health
    
    ; Log file paths
    error_log_path  db './error.log', 0
    access_log_path db './access.log', 0
    
    ; Log messages
    log_server_start db '[INFO] Server started on port 8080', 10, 0
    log_server_start_len equ $ - log_server_start
    
%ifdef WINDOWS
    ; Windows-specific data
    wsa_data        times 400 db 0
    wVersionRequested dw 0x0202  ; Winsock 2.2
%endif

section .bss
    server_fd       resq 1
    client_fd       resq 1
    error_log_fd    resq 1
    access_log_fd   resq 1
    request_buffer  resb BUFFER_SIZE
    response_buffer resb BUFFER_SIZE
    number_buffer   resb 32
    log_buffer      resb 512
    
%ifdef LINUX
    sockaddr_in:
        sin_family  resw 1
        sin_port    resw 1
        sin_addr    resd 1
        sin_zero    resb 8
%endif

%ifdef WINDOWS
    sockaddr_in     resb 16
%endif

section .text
    global _start

_start:
%ifdef LINUX
    ; Linux entry point
    ; Open log files
    call open_log_files
    
    ; Log server start
    call log_startup
    
    call setup_server
    call server_loop
    
    ; Close log files before exit
    mov rax, SYS_CLOSE
    mov rdi, [rel error_log_fd]
    syscall
    
    mov rax, SYS_CLOSE
    mov rdi, [rel access_log_fd]
    syscall
    
    ; Exit
    mov rax, SYS_EXIT
    xor rdi, rdi
    syscall
%endif

%ifdef WINDOWS
    ; Windows entry point
    ; Initialize Winsock
    sub rsp, 40
    lea rcx, [rel wVersionRequested]
    lea rdx, [rel wsa_data]
    call WSAStartup
    test eax, eax
    jnz exit_app
    
    call setup_server
    call server_loop
    
    call WSACleanup
    
exit_app:
    xor ecx, ecx
    call ExitProcess
%endif

; Setup server socket
setup_server:
    push rbp
    mov rbp, rsp
    
%ifdef LINUX
    ; Print startup message
    mov rax, SYS_WRITE
    mov rdi, 1
    lea rsi, [rel server_start]
    mov rdx, server_start_len
    syscall
    
    ; Create socket: socket(AF_INET, SOCK_STREAM, 0)
    mov rax, SYS_SOCKET
    mov rdi, AF_INET
    mov rsi, SOCK_STREAM
    xor rdx, rdx
    syscall
    
    test rax, rax
    js .error
    mov [rel server_fd], rax
    
    ; Setup sockaddr_in structure
    mov word [rel sin_family], AF_INET
    mov word [rel sin_port], ((PORT >> 8) | (PORT << 8)) & 0xFFFF  ; htons
    mov dword [rel sin_addr], INADDR_ANY
    
    ; Bind socket
    mov rax, SYS_BIND
    mov rdi, [rel server_fd]
    lea rsi, [rel sockaddr_in]
    mov rdx, 16
    syscall
    
    test rax, rax
    js .error
    
    ; Listen
    mov rax, SYS_LISTEN
    mov rdi, [rel server_fd]
    mov rsi, BACKLOG
    syscall
    
    test rax, rax
    js .error
%endif

%ifdef WINDOWS
    sub rsp, 32
    
    ; Create socket
    mov ecx, AF_INET
    mov edx, SOCK_STREAM
    xor r8d, r8d
    call socket
    
    cmp rax, -1
    je .error
    mov [rel server_fd], rax
    
    ; Setup sockaddr_in structure
    mov word [rel sockaddr_in], AF_INET
    mov ax, ((PORT >> 8) | (PORT << 8)) & 0xFFFF
    mov word [rel sockaddr_in + 2], ax
    mov dword [rel sockaddr_in + 4], 0  ; INADDR_ANY
    
    ; Bind
    mov rcx, [rel server_fd]
    lea rdx, [rel sockaddr_in]
    mov r8d, 16
    call bind
    
    test eax, eax
    jnz .error
    
    ; Listen
    mov rcx, [rel server_fd]
    mov edx, BACKLOG
    call listen
    
    test eax, eax
    jnz .error
    
    add rsp, 32
%endif
    
    leave
    ret
    
.error:
%ifdef LINUX
    mov rax, SYS_EXIT
    mov rdi, 1
    syscall
%endif
%ifdef WINDOWS
    add rsp, 32
    mov ecx, 1
    call ExitProcess
%endif

; Main server loop
server_loop:
    push rbp
    mov rbp, rsp
    
.accept_loop:
%ifdef LINUX
    ; Accept connection
    mov rax, SYS_ACCEPT
    mov rdi, [rel server_fd]
    xor rsi, rsi
    xor rdx, rdx
    syscall
    
    test rax, rax
    js .accept_loop
    mov [rel client_fd], rax
    
    ; Read request
    mov rax, SYS_READ
    mov rdi, [rel client_fd]
    lea rsi, [rel request_buffer]
    mov rdx, BUFFER_SIZE
    syscall
%endif

%ifdef WINDOWS
    sub rsp, 32
    
    ; Accept connection
    mov rcx, [rel server_fd]
    xor rdx, rdx
    xor r8, r8
    call accept
    
    cmp rax, -1
    je .accept_loop
    mov [rel client_fd], rax
    
    ; Receive request
    mov rcx, [rel client_fd]
    lea rdx, [rel request_buffer]
    mov r8d, BUFFER_SIZE
    xor r9d, r9d
    call recv
    
    add rsp, 32
%endif
    
    ; Process request and send response
    call process_request
    
%ifdef LINUX
    ; Close client socket
    mov rax, SYS_CLOSE
    mov rdi, [rel client_fd]
    syscall
%endif

%ifdef WINDOWS
    sub rsp, 32
    mov rcx, [rel client_fd]
    call closesocket
    add rsp, 32
%endif
    
    jmp .accept_loop
    
    leave
    ret

; Process HTTP request
process_request:
    push rbp
    mov rbp, rsp
    
    ; Check for GET /
    lea rdi, [rel request_buffer]
    lea rsi, [rel path_root]
    mov rcx, path_root_len
    call compare_strings
    test rax, rax
    jnz .check_status
    
    ; Send HTML response
    call send_html_response
    jmp .done
    
.check_status:
    ; Check for GET /api/status
    lea rdi, [rel request_buffer]
    lea rsi, [rel path_status]
    mov rcx, path_status_len
    call compare_strings
    test rax, rax
    jnz .check_time
    
    ; Send status JSON
    call send_status_response
    jmp .done
    
.check_time:
    ; Check for GET /api/time
    lea rdi, [rel request_buffer]
    lea rsi, [rel path_time]
    mov rcx, path_time_len
    call compare_strings
    test rax, rax
    jnz .check_health
    
    ; Send time JSON
    call send_time_response
    jmp .done
    
.check_health:
    ; Check for GET /health
    lea rdi, [rel request_buffer]
    lea rsi, [rel path_health]
    mov rcx, path_health_len
    call compare_strings
    test rax, rax
    jnz .not_found
    
    ; Send health JSON
    call send_health_response
    jmp .done
    
.not_found:
    ; Send 404 response
    call send_404_response
    
.done:
    leave
    ret

; Compare strings (rdi = str1, rsi = str2, rcx = length)
; Returns 0 in rax if equal, non-zero otherwise
compare_strings:
    push rbp
    mov rbp, rsp
    
    xor rax, rax
.loop:
    test rcx, rcx
    jz .equal
    
    mov al, byte [rdi]
    mov dl, byte [rsi]
    cmp al, dl
    jne .not_equal
    
    inc rdi
    inc rsi
    dec rcx
    jmp .loop
    
.equal:
    xor rax, rax
    leave
    ret
    
.not_equal:
    mov rax, 1
    leave
    ret

; Send HTML response for root path
send_html_response:
    push rbp
    mov rbp, rsp
    push rbx
    
    lea rbx, [rel response_buffer]
    xor rcx, rcx
    
    ; HTTP 200 OK
    lea rsi, [rel http_200]
    mov rdx, http_200_len
    call append_to_buffer
    
    ; Content-Type: text/html
    lea rsi, [rel content_html]
    mov rdx, content_html_len
    call append_to_buffer
    
    ; Content-Length
    lea rsi, [rel content_length]
    mov rdx, content_length_len
    call append_to_buffer
    
    mov rax, html_body_len
    call number_to_string
    call append_to_buffer
    
    lea rsi, [rel header_end]
    mov rdx, header_end_len
    call append_to_buffer
    
    ; End headers
    lea rsi, [rel header_end]
    mov rdx, header_end_len
    call append_to_buffer
    
    ; Body
    lea rsi, [rel html_body]
    mov rdx, html_body_len
    call append_to_buffer
    
    ; Send response
    call send_response
    
    pop rbx
    leave
    ret

; Send JSON status response
send_status_response:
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
    
    mov rax, json_status_len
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
    lea rsi, [rel json_status]
    mov rdx, json_status_len
    call append_to_buffer
    
    ; Send response
    call send_response
    
    pop rbx
    leave
    ret

; Send JSON time response
send_time_response:
    push rbp
    mov rbp, rsp
    push rbx
    push r12
    
    ; Get current time
%ifdef LINUX
    mov rax, SYS_TIME
    xor rdi, rdi
    syscall
    mov r12, rax  ; Save timestamp
%endif

%ifdef WINDOWS
    sub rsp, 40
    lea rcx, [rsp + 32]
    call GetSystemTimeAsFileTime
    mov rax, [rsp + 32]
    ; Convert Windows FILETIME to Unix timestamp (simplified)
    mov rbx, 10000000
    xor rdx, rdx
    div rbx
    sub rax, 11644473600  ; Difference between 1601 and 1970
    mov r12, rax
    add rsp, 40
%endif
    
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
    
    ; Calculate content length (json_time_pre + timestamp digits + json_time_post)
    mov rax, r12
    push rcx
    call number_to_string
    mov r12, rdx  ; Save timestamp string length
    pop rcx
    
    lea rsi, [rel content_length]
    mov rdx, content_length_len
    call append_to_buffer
    
    mov rax, json_time_pre_len
    add rax, r12
    add rax, json_time_post_len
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
    lea rsi, [rel json_time_pre]
    mov rdx, json_time_pre_len
    call append_to_buffer
    
    ; Get timestamp again for body
%ifdef LINUX
    mov rax, SYS_TIME
    xor rdi, rdi
    syscall
%endif
%ifdef WINDOWS
    sub rsp, 40
    lea rcx, [rsp + 32]
    call GetSystemTimeAsFileTime
    mov rax, [rsp + 32]
    mov rbx, 10000000
    xor rdx, rdx
    div rbx
    sub rax, 11644473600
    add rsp, 40
%endif
    
    call number_to_string
    call append_to_buffer
    
    lea rsi, [rel json_time_post]
    mov rdx, json_time_post_len
    call append_to_buffer
    
    ; Send response
    call send_response
    
    pop r12
    pop rbx
    leave
    ret

; Send 404 response
send_404_response:
    push rbp
    mov rbp, rsp
    push rbx
    
    lea rbx, [rel response_buffer]
    xor rcx, rcx
    
    ; HTTP 404
    lea rsi, [rel http_404]
    mov rdx, http_404_len
    call append_to_buffer
    
    ; Content-Type: application/json
    lea rsi, [rel content_json]
    mov rdx, content_json_len
    call append_to_buffer
    
    ; Content-Length
    lea rsi, [rel content_length]
    mov rdx, content_length_len
    call append_to_buffer
    
    mov rax, json_404_len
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
    lea rsi, [rel json_404]
    mov rdx, json_404_len
    call append_to_buffer
    
    ; Send response
    call send_response
    
    pop rbx
    leave
    ret

; Append data to response buffer
; rsi = source, rdx = length, rbx = buffer base, rcx = current offset
; Returns updated rcx
append_to_buffer:
    push rdi
    push rax
    
    lea rdi, [rbx + rcx]
    mov rax, rcx
    add rax, rdx
    mov rcx, rax
    
.copy:
    test rdx, rdx
    jz .done
    
    mov al, byte [rsi]
    mov byte [rdi], al
    inc rsi
    inc rdi
    dec rdx
    jmp .copy
    
.done:
    pop rax
    pop rdi
    ret

; Convert number to ASCII string
; rax = number
; Returns string in number_buffer, length in rdx
number_to_string:
    push rbp
    mov rbp, rsp
    push rbx
    push rdi
    
    lea rdi, [rel number_buffer]
    add rdi, 31  ; Start from end of buffer
    mov byte [rdi], 0
    dec rdi
    
    mov rbx, 10
    xor rcx, rcx
    
.convert:
    xor rdx, rdx
    div rbx
    add dl, '0'
    mov byte [rdi], dl
    dec rdi
    inc rcx
    
    test rax, rax
    jnz .convert
    
    inc rdi
    lea rsi, [rdi]
    mov rdx, rcx
    
    pop rdi
    pop rbx
    leave
    ret

; Send response buffer
; Expects rcx to contain response length
send_response:
    push rbp
    mov rbp, rsp
    push r12
    
    mov r12, rcx  ; Save length
    
%ifdef LINUX
    mov rax, SYS_WRITE
    mov rdi, [rel client_fd]
    lea rsi, [rel response_buffer]
    mov rdx, r12
    syscall
%endif

%ifdef WINDOWS
    sub rsp, 32
    mov rcx, [rel client_fd]
    lea rdx, [rel response_buffer]
    mov r8, r12  ; Length
    xor r9d, r9d
    call send
    add rsp, 32
%endif
    
    pop r12
    leave
    ret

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
