# The busiest processes right now.
# Input: which=1 state of the checks, which=2 and which=3 output of ps, `wait` seconds apart.
# Variables: now, wake, max_gap, percent, wait.
# Prints: name, PID, load in percent, busy for, running for.
BEGIN {
  OFS = "\t"
  for (i = split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", names, " "); i > 0; i--) month[names[i]] = i
}

which == 1 {
  split($0, s, "\t")
  if (FNR == 1) since = now - s[2]
  else busy[s[1]] = s[4]
  # The time after the last check counts only if that check is recent and the Mac did not sleep.
  if (FNR == 1 && (since < 0 || since > max_gap || wake > s[2])) since = 0
  next
}

{
  parse($0)
}

which == 2 {
  cpu[key] = used
  next
}

key in cpu {
  load = 100 * (used - cpu[key]) / wait
  if (load < 1) next
  long = (busy[key] > 0 && load >= percent) ? duration(busy[key] + since) : "-"
  age = now - epoch($6, month[$3], $4, $5)
  print name, $1, sprintf("%.0f", load), long, duration(age > 0 ? age : 0)
}

# Seconds since 1970 for a date in UTC.
function epoch(y, m, d, clock, part) {
  split(clock, part, ":")
  if (m < 3) {
    y--
    m += 12
  }
  return (365 * y + int(y / 4) - int(y / 100) + int(y / 400) + int((153 * (m - 3) + 2) / 5) + d - 719469) * 86400 \
    + part[1] * 3600 + part[2] * 60 + part[3]
}
