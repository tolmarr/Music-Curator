# Ticket 3 - Undo Logging Recovery Example

Aga

A paper example of undo logging (Garcia-Molina et al. 2008, §17.2.3), using positions from seed list 1.

| Element | Meaning | Starting value |
|---|---|---|
| A | position of Airbag (list 1, song 1) | 1 |
| B | position of Paranoid Android (list 1, song 2) | 2 |
| C | position of Subterranean Homesick Alien (list 1, song 3) | 3 |

- T1 renumbers the first two songs in steps of 10: A = 10, B = 20.
- T2 renumbers song 3 and moves Airbag to the end: C = 30, A = 40.

T1 commits and its log is flushed. T2 outputs C, then the system crashes before A is output and before `<COMMIT T2>` is written.

## Undo rules

- (U1) The log record `<T, X, v>` must be on disk before the new value of X is output to disk.
- (U2) All of T's changes must be output to disk before `<COMMIT T>` is written, and the log is then flushed.

## Log and execution

`t` is the transaction's local variable. `v` in `<T, X, v>` is the old value.

| Action | t | Mem A | Mem B | Mem C | Disk A | Disk B | Disk C | Log |
|---|---|---|---|---|---|---|---|---|
| | | | | | 1 | 2 | 3 | `<START T1>` |
| READ(A, t) | 1 | 1 | | | 1 | 2 | 3 | |
| t := t * 10 | 10 | 1 | | | 1 | 2 | 3 | |
| WRITE(A, t) | 10 | 10 | | | 1 | 2 | 3 | `<T1, A, 1>` |
| READ(B, t) | 2 | 10 | 2 | | 1 | 2 | 3 | |
| t := t * 10 | 20 | 10 | 2 | | 1 | 2 | 3 | |
| WRITE(B, t) | 20 | 10 | 20 | | 1 | 2 | 3 | `<T1, B, 2>` |
| FLUSH LOG | | | | | | | | |
| OUTPUT(A) | 20 | 10 | 20 | | 10 | 2 | 3 | |
| OUTPUT(B) | 20 | 10 | 20 | | 10 | 20 | 3 | |
| | | | | | | | | `<COMMIT T1>` |
| FLUSH LOG | | | | | | | | |
| | | | | | | | | `<START T2>` |
| READ(C, t) | 3 | 10 | 20 | 3 | 10 | 20 | 3 | |
| t := t * 10 | 30 | 10 | 20 | 3 | 10 | 20 | 3 | |
| WRITE(C, t) | 30 | 10 | 20 | 30 | 10 | 20 | 3 | `<T2, C, 3>` |
| READ(A, t) | 10 | 10 | 20 | 30 | 10 | 20 | 3 | |
| t := 40 | 40 | 10 | 20 | 30 | 10 | 20 | 3 | |
| WRITE(A, t) | 40 | 40 | 20 | 30 | 10 | 20 | 3 | `<T2, A, 10>` |
| FLUSH LOG | | | | | | | | |
| OUTPUT(C) | 40 | 40 | 20 | 30 | 10 | 20 | 30 | |
| CRASH | | | | | 10 | 20 | 30 | |

Memory is lost in the crash. The log on disk is:

```
<START T1>
<T1, A, 1>
<T1, B, 2>
<COMMIT T1>
<START T2>
<T2, C, 3>
<T2, A, 10>
```

## Recovery

Read the log backwards. For each `<T, X, v>` where T has no `<COMMIT T>`, set X to v on disk, whatever its current value. Then write `<ABORT T>` for each incomplete transaction and flush the log.

| Action | t | Mem A | Mem B | Mem C | Disk A | Disk B | Disk C | Log |
|---|---|---|---|---|---|---|---|---|
| `<T2, A, 10>`: T2 incomplete, set A to 10 | | | | | 10 | 20 | 30 | |
| `<T2, C, 3>`: T2 incomplete, set C to 3 | | | | | 10 | 20 | 3 | |
| `<START T2>`: nothing to do | | | | | 10 | 20 | 3 | |
| `<COMMIT T1>`: T1 is committed | | | | | 10 | 20 | 3 | |
| `<T1, B, 2>`: T1 committed, skip | | | | | 10 | 20 | 3 | |
| `<T1, A, 1>`: T1 committed, skip | | | | | 10 | 20 | 3 | |
| `<START T1>`: nothing to do | | | | | 10 | 20 | 3 | |
| | | | | | 10 | 20 | 3 | `<ABORT T2>` |
| FLUSH LOG | | | | | 10 | 20 | 3 | |

## Final values on disk

| Element | Song | Value | From |
|---|---|---|---|
| A | Airbag | 10 | T1 (committed) |
| B | Paranoid Android | 20 | T1 (committed) |
| C | Subterranean Homesick Alien | 3 | original value; T2 undone |

## Why this works

- **T1 survives (U2).** T1 output A and B before `<COMMIT T1>` was written and flushed. Once `<COMMIT T1>` is on disk, every change T1 made is already on disk too, so recovery leaves T1 alone.
- **T2 can be undone (U1).** `<T2, C, 3>` was flushed before C = 30 was output, so the old value of C was on disk before the new one. Recovery puts C back to 3 even though 30 had already reached disk. A was never output, so setting it back to 10 changes nothing; undo writes the old value whatever the current value is.
