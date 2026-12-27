# Compares the process list with the previous check.
# Input: which=1 state, which=2 ignore list, which=3 output of ps.
# Variables: now, wake, min_gap, max_gap, percent, checks, repeat, alerts (file).
# Prints the new state. The last line of `alerts` is always the summary for the log.
BEGIN {
  FS = OFS = "\t"
}

which == 1 && FNR == 1 {
  previous = $2
  next
}

which == 1 {
  cpu[$1] = $2
  streak[$1] = $3
  busy[$1] = $4
  reported[$1] = $5
  next
}

which == 2 {
  ignored[$0] = 1
  next
}

which == 3 && !started {
  started = 1
  elapsed = now - previous
  counts = previous > 0 && wake <= previous && elapsed >= min_gap && elapsed <= max_gap
  print "time", now
}

which == 3 {
  # PID, five fields of the start time, CPU time, path with spaces
  split($0, f, " ")
  key = f[1] "_" f[3] "_" f[4] "_" f[5] "_" f[6]
  used = seconds(f[7])
  name = $0
  sub(/^ *([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)([^ ]+ +)/, "", name)
  sub(/^.*\//, "", name)
  gsub(/[[:cntrl:]]/, "", name)
  if (name in ignored) next
  name = substr(name, 1, 60)

  s = streak[key] + 0
  b = busy[key] + 0
  r = reported[key] + 0
  if (counts && (key in cpu)) {
    load = 100 * (used - cpu[key]) / elapsed
    if (load > top) {
      top = load
      top_name = name
    }
    if (load + 0.000001 >= percent) {
      s++
      b += elapsed
      if (s >= checks && (r == 0 || r > now || now - r >= repeat)) {
        r = now
        printf "%s\t%s is using a lot of CPU\t%.0f%% of a core for %s (PID %s)\n", key, name, load, duration(b), f[1] > alerts
      }
    } else {
      s = b = r = 0
    }
  }
  print key, used, s, b, r
}

END {
  if (counts)
    printf "summary\tcheck: %d s, busiest %s %.0f%%\n", elapsed, (top_name == "" ? "none" : top_name), top > alerts
  else
    printf "summary\tcheck: interval not counted\n" > alerts
}

# [days-][hours:]minutes:seconds
function seconds(text, part, n, i, total, days) {
  days = 0
  if (split(text, part, "-") == 2) {
    days = part[1]
    text = part[2]
  }
  n = split(text, part, ":")
  for (i = 1; i <= n; i++) total = total * 60 + part[i]
  return total + days * 86400
}

function duration(s) {
  if (s < 90) return "1 minute"
  return (s < 7200) ? (int(s / 60 + 0.5) " minutes") : (int(s / 3600 + 0.5) " hours")
}
