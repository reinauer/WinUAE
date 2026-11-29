#include <winsock2.h>
#include <stdio.h>

int main(void)
{
    WSADATA data;
    struct sockaddr_in address = {0};
    SOCKET listener, client, server;
    int length = sizeof(address), result, error;
    char byte = '?';
    fd_set exceptions;
    struct timeval timeout = {1, 0};
    WSAPOLLFD pollfd = {0};
    unsigned long nonblocking = 1;
    FILE *output = stdout;
    if (!output) return 3;
    setbuf(output, NULL);
    fprintf(output, "Starting Winsock probe\n");
    WSAStartup(MAKEWORD(2, 2), &data);
    listener = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    client = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = htonl(INADDR_LOOPBACK);
    if (bind(listener, (struct sockaddr *)&address, length) || listen(listener, 1) ||
        getsockname(listener, (struct sockaddr *)&address, &length) ||
        connect(client, (struct sockaddr *)&address, length)) return 2;
    server = accept(listener, NULL, NULL);
    ioctlsocket(server, FIONBIO, &nonblocking);
    result = send(client, "!", 1, MSG_OOB);
    fprintf(output, "send MSG_OOB: result=%d error=%d\n", result, WSAGetLastError());
    pollfd.fd = server; pollfd.events = POLLRDBAND;
    result = WSAPoll(&pollfd, 1, 1000);
    error = WSAGetLastError();
    fprintf(output, "WSAPoll: result=%d ready=%x error=%d\n", result, pollfd.revents, error);
    FD_ZERO(&exceptions); FD_SET(server, &exceptions);
    result = select(0, NULL, NULL, &exceptions, &timeout);
    error = WSAGetLastError();
    fprintf(output, "select exceptfds: result=%d ready=%d error=%d\n", result, FD_ISSET(server, &exceptions), error);
    result = recv(server, &byte, 1, MSG_OOB);
    fprintf(output, "recv MSG_OOB: result=%d byte=%c error=%d\n", result, byte, WSAGetLastError());
    closesocket(server); closesocket(client); closesocket(listener);
    client = socket(AF_INET, SOCK_STREAM, IPPROTO_TCP);
    ioctlsocket(client, FIONBIO, &nonblocking);
    result = connect(client, (struct sockaddr *)&address, sizeof(address));
    fprintf(output, "refused connect: result=%d error=%d\n", result, WSAGetLastError());
    FD_ZERO(&exceptions); FD_SET(client, &exceptions);
    timeout.tv_sec = 10; timeout.tv_usec = 0;
    result = select(0, NULL, NULL, &exceptions, &timeout);
    fprintf(output, "refused select: result=%d ready=%d\n", result, FD_ISSET(client, &exceptions));
    if (result != 1 || !FD_ISSET(client, &exceptions)) return 4;
    for (int i = 0; i < 3; i++) {
        error = 0; length = sizeof(error);
        result = getsockopt(client, SOL_SOCKET, SO_ERROR, (char *)&error, &length);
        fprintf(output, "SO_ERROR read %d: result=%d pending=%d\n", i, result, error);
    }
    closesocket(client);
    WSACleanup();

    return 0;
}
