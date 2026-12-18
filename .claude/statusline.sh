#!/usr/bin/env bash
# Status line: Model | Effort | ctx | last prompt tokens | session left till time | week left till date
input=$(cat)
transcript=$(jq -r '.transcript_path // empty' <<<"$input")

# Tokens of all API requests since the last real user prompt (deduped by message id).
# ponytail: reads only the last 500 transcript lines; a longer prompt undercounts.
last='-'
if [ -f "$transcript" ]; then
  last=$(tail -n 500 "$transcript" | jq -rs '
    (map(.type == "user" and (.message.content | type) == "string") | rindex(true) // -1) as $i
    | .[($i + 1):]
    | map(select(.type == "assistant" and .message.usage != null))
    | unique_by(.message.id)
    | map(.message.usage) as $u
    | ([$u[] | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)] | add // 0) as $in
    | ([$u[] | .output_tokens // 0] | add // 0) as $out
    | "\($in / 1000 | floor)k in/\($out / 1000 * 10 | floor / 10)k out"
  ')
fi

jq -r --arg last "$last" '
  def k: . / 1000 | floor | "\(.)k";
  def left(r; fmt): if r.used_percentage == null then "?" else "\(100 - r.used_percentage | floor)% left till \(r.resets_at | strflocaltime(fmt))" end;
  .context_window as $c
  | [
      .model.display_name,
      (.effort.level // "default"),
      "ctx \(($c.total_input_tokens // 0) | k)/\(($c.context_window_size // 200000) | k) (\($c.used_percentage // 0 | floor)%)",
      "last \($last)",
      (.prompt_cache as $p | if $p.hit_ratio == null then empty else "cache \($p.hit_ratio * 100 | floor)%\(if $p.warm == false then " cold" else "" end)\(if ($p.misses // 0) > 0 then " \($p.misses) miss" else "" end)" end),
      "session \(left(.rate_limits.five_hour; "%H:%M"))",
      "week \(left(.rate_limits.seven_day; "%d %b %H:%M"))"
    ]
  | join(" | ")
' <<<"$input"
