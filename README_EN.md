# sysMaster ([http://sysmaster.online](http://sysmaster.online))

English | [简体中文](./README.md)

## Challenges

PID 1 is a key system process and is responsible for system initialization and runtime service management. It faces the following challenges:

- **1. Poor reliability:** PID 1 is a key process. When it is faulty, the OS must be restarted to rectify the fault.
- **2. High complexity**: systemd becomes the de facto standard of PID 1. It introduces many new concepts and tools, and has complex dependencies. It is difficult to tailor the concepts and tools based on actual application scenarios.
- **3. Poor compatibility:** Its support for cloud, edge, and embedded scenarios is poor, failing to meet all-scenario requirements.

**Industry Requirements**

- **High reliability requirements in server and embedded scenarios:** To reduce the number of memory security issues to 0. Memory issues that are extremely difficult to locate should be reduced and mitigated to reduce the impact of system breakdown.
- **No system breakdown and no impact on services**: To pursue ultimate reliability with the "zero downtime" feature.
- **Efficient and intelligent O&M in cloud scenarios:** As there is a lack of efficient methods for host O&M, the container OS requires PID 1 to be simplified.
- **Independently-developed and controllable core software for software replacement:** To focus on key open-source software. In terms of sensitive/competitive root components, root technologies should be independently developed and controllable.

## Vision

1. Short-term competitiveness: ultimate reliability and system startup speed
   - **Zero downtime**: Technologies such as status export and savepoint are used to achieve fault self-healing within seconds, which ensures that PID 1 remains online at all times and services remain unaffected.
   - **Quick startup**: Decoupling, deduplication, and simplified mirroring shorten the server restart time from 3 to 5 minutes to 1 minute (peer vendors: 5 minutes).
2. Long-term competitiveness: All-scenario application and higher cloud platform O&M efficiency
   - **All-scenario application**: support for cloud, edge, and device scenarios, unified init, as well as bare metal servers, VMs, and containers
   - **Container OS**: Kernel + sysMaster = Container OS base. By interconnecting with Kubernetes and OpenStack, the container OS works with KubeOS to improve O&M efficiency by X times in cloud scenarios.

Overall strategy: To focus on the minimum functional system, develop core functions or components and use non-core functions or components provided by community solutions in parallel, and implement drawer-style replacement of independent components, achieving the use of self-developed systemd.

1. Scenario-based: Split systemd functions into layers based on application scenarios. Gradually develop, test, and replace functions, starting with the easiest scenarios.
2. Multiple solutions: For core functions and components that have no community alternatives, use self-developed rewritten solutions. For other functions and components, use community software that has no supply risks.
3. Paced: Develop one core competitive ability per year, and have three core competitive abilities developed by 2024. Work will be carried out along three lines: development, implementation, and replacement.

## sysMaster: A New PID 1 Implementation Solution, Achieving Self-Healing Within Seconds and Ensuring 24/7 System Uptime

sysMaster aims to improve the traditional init daemon with a 1+1+N architecture.

- init: new PID 1, featuring simplified functions, KLOC, and ultimate reliability.
- core: undertakes original core functions of systemd and incorporates the high-reliability framework and plugin mechanism to enable quick self-healing upon crashes, live upgrades, and flexible assembly capabilities.
- exts: offers a set of components that deliver independent system functions, which are coupled in traditional PID 1; supports drawer-style replacement of systemd components and scenario-based and regular replacement.

**We strive to build three key competitive advantages:**

1. Ultimate reliability — **zero downtime**
   - Simplified architecture: 1+1+N, simplified init; component-based provision of non-core functions
   - Ultimate reliability: fault detection + recovery within seconds, root process always online
   - Memory security: zero memory issues, self-healing after faults
2. Ultra-lightweight — **fast startup**
   - Fewer resources: memory usage reduced by 10%
   - Faster speed: startup speed improved by 15%
3. Optimal experience — **simplified image**
   - Easy O&M: live update, on-demand tailoring, and convenient deployment/O&M
   - Ecosystem compatibility: systemd conversion tool for ecosystem compatibility
   - Plug-in mechanism: flexible extension of multiple service types

## Build

First, download the repository code and run commands to pre-install project dependencies and set up the development environment. The project is primarily built on Rust 1.57. Use `pre-commit`` for git commit checks.

```sh
sh ./build.sh
```

Next, you can use the provided script to build the program. You can also refer to the action in `.pre-commit-config.yaml` to build the program.

```sh
sh ci/01-pre-commit.sh

# Format check

cargo clippy -vvv --all-targets --features "default" --all -- -Dwarnings

# Build

cargo build --all --features "default" -v

# Test

RUST_BACKTRACE=full cargo test --all-targets --all -v -- --nocapture --show-output --test-threads=1
```

# Use

For details about how to use the program in each scenario, see the `tools` directory.

```sh
ls tools
```

You can also visit the [success stories at the official website sysmaster.online](http://sysmaster.online).

## Code Directory Structure

The source code repository is managed in workspaces mode. Each directory is a package, and each package contains a crate (in lib or bin format).
The directory of the public lib crate is prefixed with lib and is created using cargo new --lib libtests.
The directory of the bin crate of the daemon type ends with d.

```text
/ (sysmaster)
|...init (init process)
|...factory (system configuration)
|...libs (external interfaces)
|     |...libtests (test lib crate)
|     |...cgroup (cgroup lib crate)
|     |...cmdproto(cmd proto lib crate)
|...exts (sysmaster-extends component)
|     |...devmaster (daemon)
|     |...random-seed (bin)
|...core (core component of sysmaster-core)
|     |...sysmaster (bin)
|     |...libcore (internal lib)
|     |...sctl (sysmaster cli)
|     |...coms (plugin)
|          |...service (unit type crate)
|          |...socket  (unit type crate)
|          |...target  (unit type crate)
|...tools
|     |...musl_build
|     |...run_with_sd
|...docs (sysmaster.online)
|...build.sh (to prepare the environment)
```

Example:

```text
  - lib crate: libs/event, libs/basic
  - bin crate: extends/init, sysmaster
  - daemon crate: extends/udevd, extends/logind
```
