---
name: zml-lab
description: Use the zml-lab command - benchmark an LLM server (llmd, vLLM, SGLang or any OpenAI-compatible one), list, show, compare, edit, export and save its runs, say what slowed one down, and make a model's serving faster by changing the server and proving it worked. Use it whenever someone asks for a benchmark or a load test, wants saved runs looked up, compared, renamed, tagged or shared, wants a model served faster, asks why a server or a run is slow, what a change or a new build did to performance, or how two servers or runs compare, and whenever they hand over a perf run (.jsonl.gz) or mention throughput, tok/s, TTFT, inter-token latency, prefill stalls or batching, even if they never name zml-lab.
---

# zml-lab

`zml-lab` load-tests an LLM server from the client's side and keeps the runs, which it shares with the ZML-Lab app on the same computer. It measures and says what happened. Why the server does it, and what to change, is your part: see [Improve a model's serving](#improve-a-models-serving).

`zml-lab help` should print the commands. If there's no such command, ask before installing it:
- **macOS**: it comes with the ZML-Lab app, whose Settings → Command line adds it.
- **Linux**: unpack `zml-lab-cli-linux-x64.tar.gz` or `zml-lab-cli-linux-arm64.tar.gz` from the [latest release](https://github.com/elogir/zml-lab/releases/latest), and run the `zml-lab` in it.

It runs anywhere that reaches the server over http. Beside the server is best, since the network then stays out of the numbers.

## Naming a run

| You write | It is |
| --- | --- |
| `"prefill chunk 512"` | a saved run's name, or a part only it has. When several match, the error gives their numbers |
| `1`, `2`… | a saved run's number in `zml-lab ls`. 1 is the newest, so they shift with every run saved |
| `u1`, `u2`… | an unsaved run's number in `zml-lab ls --unsaved`. They shift with every run not saved, the app's included. Its name doesn't work here |
| `chunk-512.jsonl.gz` | a run file. It never shifts |

Only the last 20 unsaved runs are kept, the app's and the command's together. To come back to one later, write its file with `perf -o`, or look its number up again by name: `zml-lab ls --unsaved "chunk 512"`.

## Commands

What you'll use. `zml-lab help <command>` has the rest.

**perf** benchmarks a server: it replays ShareGPT conversations, `-c` at once for `-d` seconds (16 and 30 if not given).

```sh
zml-lab perf gpu-box:8000 -c 16 -d 120 --save --name "baseline"
zml-lab perf gpu-box:8000 -c 16 -d 120 --name "chunk 512" -o chunk-512.jsonl.gz
```

- The target is a host, or a machine saved in the app, and its port.
- `--save` puts it in the app's saved benchmarks. `-o` writes its run file, saved or not.
- The load: `--max-tokens 512 --ignore-eos` makes every reply as long, `--turns first` sends only first prompts, `--prompts short` cuts them to 512 characters. `--model` picks one when the server has several, `--reasoning low` sets the effort, `--no-warmup` skips the warm-up.
- `--zml-smi 9000` says where `zml-smi` serves chip metrics, if it isn't on its usual port.
- It takes its `-d` seconds plus a warm-up, and the first run on a computer downloads the prompts (673 MB): run it in the background or allow it the time. Ctrl-C stops it and still reports what it measured.
- Don't cut its output short with `2>&1 | head`: that ends the run, and nothing is kept.

**analyze** says what slowed a perf run and what it cost or, given two, what changed from the first to the second.

```sh
zml-lab analyze "baseline"
zml-lab analyze "baseline" chunk-512.jsonl.gz
zml-lab analyze "baseline" --at 95.7          # that moment, step by step
zml-lab analyze "baseline" --request c12-0    # one request's life
zml-lab analyze "baseline" --slowest 5
zml-lab analyze "baseline" --json             # every dip and prefill, for your own questions
```

**compare** puts runs side by side, against the first: any number in the table, up to 6 in the picture. Perf runs and chat benchmarks don't mix.

```sh
zml-lab compare "baseline" "chunk 512" u1 --markdown    # or --json, or --png compare.png
```

**show** prints a run's report: `zml-lab show "baseline"`, with `--json`, `--csv`, or `--png run.png` for the app's own picture, good to hand to a person.

**ls** lists the saved runs, the newest first. Words search names, hardware, models, tags and notes.

```sh
zml-lab ls fp8 --sort throughput --limit 5    # also --hardware, --model, --json
zml-lab ls --unsaved
```

**save** puts runs in the app's saved benchmarks: the last one not saved, or those you name.

```sh
zml-lab save --name "chunk 512"
zml-lab save chunk-512.jsonl.gz               # or u3, or the .zip of an export
```

**edit** changes a run's details: only those given, and `""` clears one. With none, it prints them. A run file is changed in place.

```sh
zml-lab edit "baseline" --hardware "4x RTX 5090" --server-commit "1a2b3c" --notes "$(cat launch.sh)"
zml-lab edit 1 2 3 --tags fp8,async           # several at once, all but --name
```

Set `--hardware` when a run says "unknown hardware". It's only known for a machine saved in the app with its hardware, or when `zml-smi` answers: not through a tunnel, nor on a plain `127.0.0.1`.

**export** writes runs as files: `zml-lab export "baseline" -o baseline.jsonl.gz`, or several as one `-o runs.zip`.

**rm** deletes runs for good. `zml-lab rm "try 3" --yes`: without `--yes` it waits for an answer. The runs are the person's: don't delete one you didn't make, unless they ask.

### What they print

Off a terminal it's plain text, the report on stdout and the rest on stderr. They exit with 0, 1 when they failed (stderr says why), or 64 for options they don't have.

**`perf` exits with 0 even when some requests failed**, and 1 only when all did. So look for "requests failed" in its report (`errorCount` in `--json`). Don't compare such a run's numbers: a request that fails at once frees its place for the next, so the load wasn't the one you asked for. Find out why they failed first: `analyze` counts them by error, and the server's log has the rest.

For a question no command answers, read the run file. It's gzipped JSON lines: a `meta` line, then a `request` line each, then `chip` samples. A request has `id`, `conversation` and `turn` (the message's place in the conversation, so they skip), `input_tokens` and `output_tokens`, and in µs from the start `sent_us`, `chunk_us` (every chunk) and `end_us`. `end_us` and `input_tokens` are null for requests the run's end cut off.

## Improve a model's serving

Measure the server, find what costs it the most, change one thing in it, and measure again. Read its code and its launch command: they're where the causes are.

**Handed only run files, with no server to change?** Go to [Only run files](#only-run-files).

### Before the first run

Find out, or ask for: what should get better (throughput at some concurrency, time to first token, the gap between tokens), the server's exact launch command, and where its code is.

**Have the server to yourself.** A run loads it fully, and two load tests at once spoil both. Ask who else uses it, the person included: the ZML-Lab app benchmarks it too. Requests in the server's log while you aren't running say somebody does.

**Running it yourself**:
- Start it in the background with its log in a file: that's where failures and crashes are explained.
- Wait until it answers (`curl -sf http://gpu-box:8000/v1/models`) before any run. Loading weights and compiling can take minutes.
- After a rebuild, check that it's the new build that answers: the version or commit it logs, or when the process started. An old process still holding the port gives a very convincing "no change".
- Stop only a server you started, by its process id. Someone else's, ask.

**Keep a journal**, a file beside your run files. For each change, write what you expect before the run, and after it what came and whether you kept it. A long session outlives what you remember of it, and the hand-over comes from there.

### 1. A baseline worth comparing to

```sh
zml-lab perf gpu-box:8000 -c 16 -d 120 --save --name "baseline"
zml-lab edit "baseline" --server-commit "$(git rev-parse --short HEAD)" --notes "$(cat launch.sh)"
```

Set its `--hardware` too if it says it's unknown.

**Run it twice**, the second as "baseline 2". Two runs of the same thing show how much the numbers move on their own, and a later change smaller than that is not a result.

**Restart the server before every run** if it caches prompts. Runs replay the same conversations, so without a restart the second one finds the first one's prompts in the cache and looks great.

Keep the same options for every run you mean to compare. Save the baseline and the changes worth keeping. What you only try can stay unsaved: give it a name and a file (`-o`), and it doesn't fill the person's list.

### 2. What costs the most

```sh
zml-lab analyze "baseline"
```

Every slot of the client's concurrency is always decoding, waiting for a first token, or empty, and the shares say where that time went. They rank what to look at first. They are not what fixing it would bring:
- **They're measured against the run's own best step.** What every step pays (padding, a copy, a slow kernel, host overhead) is in the best step too, and shows nowhere. So also ask whether the best step itself is what this hardware should take for that batch. Reading the code that makes a step can find more than the ranking does.
- **A bigger batch has a longer step.** "Requests queue … 50%" doesn't mean the fix doubles throughput.

Before the table, compare `-c` with the batch limit in the launch command. With as many slots as the server takes, nothing ever queues and a limit that's too low can't show: try both higher.

| `analyze` says | Where to look in the server | A run that isolates it |
| --- | --- | --- |
| Requests queue: at most N decode at once | the batch limit, memory for more sequences, admission | `-c` up to N and past it |
| A request's prefill slows everyone else's decoding | how prefill and decode share steps: chunk size, how often a chunk is let in, whether they're batched together; and whether the conversation's earlier turns are read again (below) | `--turns first` against `all`: long prompts are mostly conversations' history |
| The decode step grows through the run | work that follows the context held: attention, KV cache layout and copies, padding or buckets. Some of it is the nature of long contexts | `--max-tokens 512 --ignore-eos --turns first` keeps contexts short (a reasoning model fills them by itself): does the step stay flat? |
| Slots wait for first tokens | prefill speed, and what runs before it: tokenizing, queueing, allocation | `-c 1` gives the time to a first token with nothing in the way |
| Decoding stalls with nobody waiting | the host side: compilation, allocation, locks, logging | a profiler, at the times `--at` gives |
| Tokens held up on the way, not in decoding | not the server: the client's network | run beside the server, or wired |
| % of the prompt tokens are the conversation's last prompt again | a prefix cache: is there one? `analyze` says when times to first token look like one, and names the turns that seem to have missed it | `--turns first` has nothing to reuse |
| Few decoding at the very start, yet steps as long as a full batch's | requests the client hung up on, still running: the warm-up's are | `--no-warmup`; or start a long request, stop the client, time the next one |

Then look closer at the moments and requests it names, with `--at`, `--request` and `--slowest`.

### 3. A cause

Take the costliest problem you can do something about and find what in the server makes it. Keep what was measured ("a third of the others' steps take 24 ms instead of 7 while one prefills") apart from what you think explains it ("each chunk of 2,048 tokens runs in the same step"), and say what would prove you wrong. If the client's view can't tell two causes apart, use a profiler rather than guess.

Try a launch flag before a change to the code: it costs one restart.

Before changing anything, write in the journal which number should move, and by how much. That is what makes the next run a test rather than a hope. When the result is far from it, something you haven't named is at work, and that's often the better find.

### 4. One change, the same run

Change one thing. Commit it first where the person works that way, so the run can carry the commit. Rebuild, restart the server, check it's the new one that answers, and repeat the baseline's command under a name that says what changed:

```sh
zml-lab perf gpu-box:8000 -c 16 -d 120 --name "prefill chunk 512" -o chunk-512.jsonl.gz
zml-lab analyze "baseline" chunk-512.jsonl.gz     # before, then after
```

### 5. Did it work?

Read the comparison in this order:
1. **Like for like?** No request failed, and the server didn't crash or restart on the way: otherwise the numbers say nothing yet. `analyze` says when the settings differ. A faster run also gets to more later turns, with longer prompts: that counts against it, so its gain is if anything understated.
2. **The cost you aimed at**: did it move as you predicted?
3. **What you care about**: throughput, first token, between tokens, the longest gap. A smaller prefill chunk may smooth decoding and slow first tokens: say so, it's their trade to make.
4. **Against the noise** from step 1.

Better beyond the noise: keep it, and it's the new baseline. Save it, with what it ran:

```sh
zml-lab edit chunk-512.jsonl.gz --server-commit "$(git rev-parse --short HEAD)" --notes "$(cat launch.sh)"
zml-lab save chunk-512.jsonl.gz
```

No better: revert it, and note what that rules out. Either way the journal gets what came, next to what you predicted.

Then go back to step 2: the ranking has changed. Stop when the goal is met, or when what's left costs less than the noise or more than it's worth, and say which.

### Two concurrencies

Runs at another concurrency aren't better or worse, they're points of a sweep: `analyze` on two gives what a step costs whatever the batch, and what each request adds. A large fixed part says a bigger batch is nearly free throughput, at some cost to each stream; a small one, that the batch already pays for itself. Going past the batches you measured assumes the line holds and memory allows it, so run it.

### Keeping the numbers honest

- **At least 50 finished requests** for figures per request. Those per token stand on thousands sooner.
- **A p99 to a first token can be just the opening's**, when all the client's requests are sent at once. `analyze` says so when it is; a longer run dilutes it.
- **Reply lengths vary from run to run.** `--max-tokens 512 --ignore-eos` makes them all the same, the cleanest way to compare decoding. Leave it out to see real use.
- **Later turns carry the server's own answers** (not its reasoning), so two runs only send the same prompts on first turns. The line on prompts "both answered first" is the fairest comparison of decoding and of plain prefill. It can't show what a prefix cache gains.
- **Time to first token is everything up to it**: network, tokenizing, queueing, prefill. The part that doesn't follow the prompt (`analyze`: "after about 120 ms and …") is what comes before the prefill.
- **A token is a streamed chunk with text.** If a note says chunks carry several, gaps are per chunk.
- **There's nothing about the chips** unless `zml-smi` runs beside the server (`--zml-smi <port>` if it isn't on the usual one). It's worth having: a busy chip and an idle one point to different fixes.

### Only run files

Leave the files as they are: `zml-lab edit` changes them in place.

Do step 2 on each, and compare them if there are several. The header says where the client pointed, which may be a tunnel's end. Without the code, a cause is a guess: say so, and make the next run the test. Hand back:
1. **What holds it back**, with the numbers that show it.
2. **What to try first**, then next: flags before code. For each, the command, what should move and by how much, and what would prove it wrong.
3. **What the files can't tell**, and the run or profile that would.

### What to hand back

Short enough to read, for whoever runs the server:
1. **The result**: the metric before and after, and the noise.
2. **What changed**, from the journal, a row per run: the change, what you predicted, what came, kept or not.
3. **What costs the most now**, and what you'd try next.
4. **What you couldn't tell**, and the run or profile that would.
