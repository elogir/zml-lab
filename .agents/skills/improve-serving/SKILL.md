---
name: improve-serving
description: Make an LLM server faster with the zml-lab command - benchmark it, find what costs it throughput or latency, change the server, and prove the change worked. Use it whenever someone wants a model served faster (llmd, vLLM, SGLang or any OpenAI-compatible server), asks why a server or a run is slow, what a change or a new build did to performance, or how two servers or runs compare, and whenever they hand over a perf run (.jsonl.gz) or mention throughput, tok/s, TTFT, inter-token latency, prefill stalls or batching, even if they never name zml-lab.
---

# Improve a model's serving

You measure a server from the client's side, find what costs it the most, change one thing in the server, and measure again. `zml-lab` does the measuring and says what happened; why the server does it, and what to change, is your part. Read its code and its launch command.

`zml-lab help` should print the commands. If there's no such command: on macOS it comes with the ZML-Lab app (Settings → Command line), on Linux with the line in [ZML-Lab's README](https://github.com/elogir/zml-lab#from-the-terminal). It runs anywhere that reaches the server over http. Beside the server is best, since the network then stays out of the numbers.

**Handed only run files, with no server to change?** Go to [Only run files](#only-run-files).

## The loop

### 1. A baseline worth comparing to

Find out, or ask for: what should get better (throughput at some concurrency, time to first token, the gap between tokens), the server's exact launch command, and where its code is.

```sh
zml-lab perf gpu-box:8000 -c 16 -d 120 --save --name "baseline"
zml-lab edit "baseline" --server-commit "$(git rev-parse --short HEAD)" --notes "<launch command>"
```

A run takes its `-d` seconds plus a warm-up, so give it time before you call it stuck. It loads the server fully: ask before pointing it at one that others use.

**Run the baseline twice**, the second as "baseline 2". Two runs of the same thing show how much the numbers move on their own, and a later change smaller than that is not a result.

**Restart the server before every run** if it caches prompts. Runs replay the same conversations, so without a restart the second one finds the first one's prompts in the cache and looks great.

Keep the same options for every run you mean to compare.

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

Then look closer, at the moments and requests it names:

```sh
zml-lab analyze "baseline" --at 95.7          # that dip, step by step
zml-lab analyze "baseline" --request <id>     # one request's life
zml-lab analyze "baseline" --slowest 5
zml-lab analyze "baseline" --json             # every dip and prefill, for your own questions
```

### 3. A cause

Take the costliest problem you can do something about and find what in the server makes it. Keep what was measured ("a third of the others' steps take 24 ms instead of 7 while one prefills") apart from what you think explains it ("each chunk of 2,048 tokens runs in the same step"), and say what would prove you wrong. If the client's view can't tell two causes apart, use a profiler rather than guess.

Try a launch flag before a change to the code: it costs one restart.

Before changing anything, write down which number should move, and by how much. That is what makes the next run a test rather than a hope. When the result is far from it, something you haven't named is at work, and that's often the better find.

### 4. One change, the same run

Change one thing. Commit it first where the person works that way, so the run can carry the commit. Rebuild, restart the server, check it answers, and repeat the baseline's command under a name that says what changed:

```sh
zml-lab perf gpu-box:8000 -c 16 -d 120 --save --name "prefill chunk 512"
zml-lab edit "prefill chunk 512" --server-commit "$(git rev-parse --short HEAD)"
zml-lab analyze "baseline" "prefill chunk 512"     # before, then after
```

### 5. Did it work?

Read the comparison in this order:
1. **Like for like?** It says when the settings differ. A faster run also gets to more later turns, with longer prompts: that counts against it, so its gain is if anything understated.
2. **The cost you aimed at**: did it move as you predicted?
3. **What you care about**: throughput, first token, between tokens, the longest gap. A smaller prefill chunk may smooth decoding and slow first tokens: say so, it's their trade to make.
4. **Against the noise** from step 1.

Better beyond the noise: keep it, and it's the new baseline. No better: revert it, and note what that rules out. Either way write down the change, what you predicted and what came.

Then go back to step 2: the ranking has changed. Stop when the goal is met, or when what's left costs less than the noise or more than it's worth, and say which.

## Two concurrencies

Runs at another concurrency aren't better or worse, they're points of a sweep: `analyze` on two gives what a step costs whatever the batch, and what each request adds. A large fixed part says a bigger batch is nearly free throughput, at some cost to each stream; a small one, that the batch already pays for itself. Going past the batches you measured assumes the line holds and memory allows it, so run it.

## Keeping the numbers honest

- **At least 50 finished requests** for figures per request. Those per token stand on thousands sooner.
- **A p99 to a first token can be just the opening's**, when all the client's requests are sent at once. `analyze` says so when it is; a longer run dilutes it.
- **Reply lengths vary from run to run.** `--max-tokens 512 --ignore-eos` makes them all the same, the cleanest way to compare decoding. Leave it out to see real use.
- **Later turns carry the server's own answers** (not its reasoning), so two runs only send the same prompts on first turns. The line on prompts "both answered first" is the fairest comparison of decoding and of plain prefill. It can't show what a prefix cache gains.
- **Time to first token is everything up to it**: network, tokenizing, queueing, prefill. The part that doesn't follow the prompt (`analyze`: "after about 120 ms and …") is what comes before the prefill.
- **A token is a streamed chunk with text.** If a note says chunks carry several, gaps are per chunk.
- **There's nothing about the chips** unless `zml-smi` runs beside the server (`--zml-smi <port>` if it isn't on the usual one). It's worth having: a busy chip and an idle one point to different fixes.

## Only run files

A file is a run: every command takes its path. `zml-lab edit` changes it in place, so leave that alone unless asked.

Do step 2 on each, and compare them if there are several. The header says where the client pointed, which may be a tunnel's end. Without the code, a cause is a guess: say so, and make the next run the test. Hand back:
1. **What holds it back**, with the numbers that show it.
2. **What to try first**, then next: flags before code. For each, the command, what should move and by how much, and what would prove it wrong.
3. **What the files can't tell**, and the run or profile that would.

## Commands you'll want

```sh
zml-lab ls                                  # saved runs, the newest first
zml-lab save --name "..."                   # the last perf run, when --save was forgotten
zml-lab compare "a" "b" "c" --markdown      # a table of any number of runs, to paste
zml-lab show "a" --png run.png              # the app's report, for the person
zml-lab export "a" "b" -o runs.zip          # their files, for another machine's zml-lab save
```

Every command takes a run's name, its number in `ls` (1 is the newest, so numbers shift with each run), or a `.jsonl.gz` file, and prints plain text when it isn't on a terminal. The saved runs are the person's: don't `rm` ones you didn't make.

For a question none of this answers, read the file (`zml-lab export` gives a saved run's). It's gzipped JSON lines: a `meta` line, then a `request` line each, then `chip` samples. A request has `id`, `conversation` and `turn` (the message's place in the conversation, so they skip), `input_tokens` and `output_tokens`, and in µs from the start `sent_us`, `chunk_us` (every chunk) and `end_us`. `end_us` and `input_tokens` are null for requests the run's end cut off.

## What to hand back

Short enough to read, for whoever runs the server:
1. **The result**: the metric before and after, and the noise.
2. **What changed**, a row per run: the change, what you predicted, what came, kept or not.
3. **What costs the most now**, and what you'd try next.
4. **What you couldn't tell**, and the run or profile that would.
