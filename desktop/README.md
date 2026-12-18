# litewheel headless runner

The `litewheel-desktop` crate provides pure headless CLI tools for automated testing, capture, and agentic control:

- `eapp` — headless EAPP runner (`--cycles`, `--control`, startup PPM capture, `EAPP_GL_CAPTURE_*` trace fixtures)
- `litewheel-ctl` — TCP client for driving a running `eapp --control 127.0.0.1:PORT` session

## Build

```sh
cargo build --release -p litewheel-desktop --bin eapp --bin litewheel-ctl
```

## Run headless

```sh
target/release/eapp /path/to/Games_RO/66666 --cycles 30000000
```

Drive interactively over TCP:

```sh
target/release/eapp /path/to/Games_RO/66666 --control 127.0.0.1:7777
target/release/litewheel-ctl press action 3 \; wait 30 \; shot out.png
```
