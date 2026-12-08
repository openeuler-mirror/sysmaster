/*
 * Description: fork child processes, write the first child pid to the pidfile.
 * If a fake pid is given, write it instead.
 */

#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

int main(int argc, char *argv[])
{
    int sec = atoi(argv[1]);
    const char *pidfile = argv[2];
    const char *fake_pid = argc > 3 ? argv[3] : NULL;
    pid_t pid;

    pid = fork();
    if (pid == 0) {
        sleep(sec);
        return 0;
    }

    FILE *fp = fopen(pidfile, "w");
    if (fp != NULL) {
        if (fake_pid != NULL) {
            fprintf(fp, "%s\n", fake_pid);
        } else {
            fprintf(fp, "%d\n", pid);
        }
        fclose(fp);
    }

    // fork another child process, keep the unit cgroup non-empty
    pid = fork();
    if (pid == 0) {
        sleep(sec);
        return 0;
    }

    return 0;
}
