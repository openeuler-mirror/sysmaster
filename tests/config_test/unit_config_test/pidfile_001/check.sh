#!/usr/bin/env bash

work_dir="$(dirname "$0")"
source "${work_dir}"/util_lib.sh

set +e
sec=100
pidfile=/run/pidfile

# usage: a forking daemon running as an unprivileged user writes its own main
# pid into a pidfile owned by itself, the pid must be adopted because it is
# inside the unit cgroup, and the service must run normally
function test01() {
    log_info "===== test01 ====="
    cp -arf "${work_dir}"/tmp_units/fork.service "${SYSMST_LIB_PATH}" || return 1
    sed -i '/ExecStart/a PIDFile='"${pidfile}" ${SYSMST_LIB_PATH}/fork.service
    sed -i '/PIDFile/a User=nobody' "${SYSMST_LIB_PATH}"/fork.service
    sed -i "s#^ExecStart=.*#ExecStart=/opt/pidfile_game ${sec} ${pidfile}#" "${SYSMST_LIB_PATH}"/fork.service
    touch "${pidfile}"
    chown nobody "${pidfile}"
    sctl daemon-reload
    sctl restart fork
    check_status fork active
    expect_eq $? 0 || return 1

    main_pid="$(get_pids fork)"
    daemon_pids="$(ps -elf | grep -v grep | grep pidfile_game | awk '{print $4}')"
    echo "main_pid: ${main_pid}, daemon_pids: ${daemon_pids}"
    echo "${daemon_pids}" | grep -w "${main_pid}"
    expect_eq $? 0 || return 1

    sctl stop fork
    check_status fork inactive
    expect_eq $? 0 || return 1
}

# usage: a pidfile owned by an unprivileged user references a pid outside of
# the unit cgroup, the pid must be refused, and stopping the service must not
# kill the referenced process
function test02() {
    log_info "===== test02 ====="
    /usr/bin/sleep 1000 &
    victim_pid=$!

    sed -i "s#^ExecStart=.*#ExecStart=/opt/pidfile_game ${sec} ${pidfile} ${victim_pid}#" "${SYSMST_LIB_PATH}"/fork.service
    sctl daemon-reload
    sctl restart fork
    sleep 3
    ps -p "${victim_pid}" -o comm= | grep -qw sleep
    expect_eq $? 0 || return 1

    sctl stop fork
    check_status fork inactive
    expect_eq $? 0 || return 1

    ps -p "${victim_pid}" -o comm= | grep -qw sleep
    expect_eq $? 0 || return 1
    kill -9 "${victim_pid}"
    rm -f "${pidfile}"
}

run_sysmaster || exit 1
test01 || exit 1
test02 || exit 1
exit "${EXPECT_FAIL}"
