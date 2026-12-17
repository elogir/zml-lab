<p align="center">
  <img src="assets/images/zml_logo.png" width="120" alt="ZML-Lab logo">
</p>

<h1 align="center">ZML-Lab</h1>

<p align="center">
  A macOS and Linux workbench for launching LLM inference servers and measuring them.
</p>

<p align="center">
  <a href="https://github.com/elogir/zml-lab/releases/latest"><img src="https://img.shields.io/github/v/release/elogir/zml-lab?label=release&color=blue" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/platform-macOS%20%7C%20Linux-lightgrey" alt="macOS and Linux">
  <a href="https://flutter.dev"><img src="https://img.shields.io/badge/made%20with-Flutter%203.50-02569B?logo=flutter" alt="Made with Flutter"></a>
  <a href="https://dart.dev"><img src="https://img.shields.io/badge/Dart-3.13-0175C2?logo=dart&logoColor=white" alt="Dart 3.13"></a>
</p>

> [!IMPORTANT]
> ZML-Lab is not an official ZML product.

![The Benchmark tab: 16 requests streaming, with the server running in the terminal beside it](docs/images/benchmark.png)

Start a server in the built-in terminal, point the tools at it, and watch it
work. Built around [llmd](https://github.com/zml/zml), it works with any
OpenAI-compatible endpoint.

## Install

- **macOS**: `ZML-Lab.dmg` from the
  [latest release](https://github.com/elogir/zml-lab/releases/latest).
- **Linux**, with a desktop (GTK 3, glibc 2.35 or later):
  `zml-lab-linux-x64.tar.gz` or `zml-lab-linux-arm64.tar.gz`, from the same
  place. Unpack it and run `zml_lab`. Web tabs are macOS only.
- **A server, without a screen**: just [the command](#from-the-terminal).

Both apps update themselves.

## What it does

- **Benchmark**: fires a concurrent batch at `/v1/chat/completions` and
  streams every reply live, with per-request and aggregate tok/s, TTFT and
  rendered markdown. Open any request as a multi-turn chat, switch to charts,
  copy the results or save the run.
- **Perf**: a load test. It replays ShareGPT conversations at a fixed
  concurrency for a set duration, with live throughput and in-flight charts,
  then reports TTFT, inter-token and request latency percentiles. It can also
  show chip metrics from `zml-smi`. Each run is recorded as a
  `.jsonl.gz` file you can export. It's gzipped JSON Lines with every
  chunk's arrival time, so anyone can check the numbers or write one from
  another benchmarker ([format](docs/perf-run-format.md)). The last 20 runs
  you didn't save are kept too, apart: under Unsaved in Saved benchmarks, and
  for `zml-lab save`.
- **Terminal**: a tmux-style multiplexer beside the tools, with tabs, splits
  and web tabs. Each pane is a real PTY running your login shell.
- **Saved benchmarks**: chat benchmarks and perf reports with search,
  filters, sorting, a card or table view and compare. You can also import
  `.jsonl.gz` files, with the Import button or by dropping them on the tab.
- **Machines & Endpoints**: the local box and remote hosts, each with a live
  reachability dot, plus saved endpoints (URL and API key) to aim the tools
  at.
- **Updates**: new releases from GitHub install when you quit, or sooner from
  *Restart to update*. With Auto update off, nothing downloads until you click
  *Update to …*.

## From the terminal

On macOS, Settings → Command line adds `zml-lab`, which shares the app's saved
runs, machines and benchmarker. On Linux (glibc 2.34 or later) it comes on its
own, to benchmark right beside a server, with no display or package needed:
`zml-lab-cli-linux-x64.tar.gz` or `zml-lab-cli-linux-arm64.tar.gz` from the
[latest release](https://github.com/elogir/zml-lab/releases/latest). Unpack it
and run `zml-lab`, from there or through a symlink on your `PATH`.

```sh
zml-lab perf gpu-box:8000 -c 64 -d 30 --save   # a Perf run, kept in the app
zml-lab save                                   # the last one not saved, the app's too
zml-lab ls --unsaved                           # the others: u1, u2…
zml-lab ls                                     # the saved runs, numbered
zml-lab show 1                                 # the newest one's report
zml-lab edit 1 --name "fp8" --tags tpu,fp8     # its name, tags, notes…
zml-lab edit 1 2 3 --hardware "4x TPU v7x"     # what those runs ran on
zml-lab rm 3                                   # asks first
zml-lab export 1 -o run.jsonl.gz               # a saved run's file back
zml-lab export 1 2 3 -o runs.zip               # or several
zml-lab save runs.zip                          # into the app, on another machine
zml-lab compare 2 1                            # side by side, against the first
zml-lab compare a.jsonl.gz b.jsonl.gz --png compare.png   # run files too
zml-lab analyze 1                              # what slowed it, and the cost
zml-lab analyze 1 --at 95.7                    # that moment, up close
zml-lab analyze 2 1                            # what changed between two runs
```

`analyze` says in text what the graphs show: where the run's time went, its
dips and what went on during each, what prefills cost the requests decoding,
and tokens held up by the network rather than the server.

Terminals with kitty graphics (Ghostty, kitty, WezTerm, ZML-Lab's own) show
the report as the app draws it; others get text. For scripts there's `--json`
and `--csv`. `zml-lab help <command>` lists the options, and Tab completes
commands, options, runs and machines, with the script `zml-lab completions`
prints (on macOS, Settings adds fish's).

## Screenshots

![Perf report: throughput, request rate and latency percentiles after a 30 s run at concurrency 16](docs/images/perf-report.png)

![A benchmark request opened as a chat: the streamed reply with its code block and table](docs/images/chat.png)

<sub>Screenshots were taken against `tool/fake_llm_server.py`, not a real
model.</sub>

## Build from source

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d macos
```

The Perf tab needs the prebuilt benchmarker library,
`native/libzmlbench.dylib` (see [native/README.md](native/README.md)). To try
the app without a GPU, run `python3 tool/fake_llm_server.py --port 8000` and
point the Benchmark tab at `127.0.0.1:8000`.

On Linux, `tool/linux_app.sh` builds the app and `tool/linux_cli.sh` the
command.
