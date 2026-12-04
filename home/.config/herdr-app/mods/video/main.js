// Plays a video file as a pane. ffmpeg (Homebrew's, already on the Mac) turns a few
// seconds at a time into frames under data/video-preview/, just ahead of the playhead,
// and the sound plays through macOS's afplay.
// Space or k plays / pauses, ← / → (or j / l) seek 5 s, s cycles speed 1× / 1.5× / 2× (< > step it), m mutes, Home goes to the start,
// click or drag the bar to seek, Esc closes. Commands: video.toggle, play, pause, mute, speed, forward, back. "Open" hands the file to the default app.
//
// Opened by clicking a video in the Files panel (my-files), or by hand:
//   herdr-app do pane.split '{"direction":"right","mod":"video","props":{"file":"/abs/path/clip.mp4"}}'
// `file` may be absolute or start with ~/.

import { View, div, image } from "gpui-kit";
import { v_flex, h_flex, Button } from "gpui-base";
import { props, exec, home, appHome, theme, panes, run, checking, nextCommand, settings } from "herdr";

const CACHE = "data/video-preview";
const FPS = 15; // frames shown per second
const SEG = 4; // seconds of frames per ffmpeg run
const AHEAD = 3; // runs kept ready past the playhead
const KEEP = 12; // runs kept on disk around the playhead
const AUDIO_CHUNK = 600; // seconds of sound cut per play
const RATES = [1, 1.5, 2]; // playback speeds; the speed button and s cycle through them
const TOOLS = ["/opt/homebrew/bin", "/usr/local/bin", "/usr/bin"];

const hash = (s) => [...s].reduce((h, c) => (h * 31 + c.charCodeAt(0)) >>> 0, 7).toString(36);

function resolve(file) {
  if (!file) return null;
  if (file === "~" || file.startsWith("~/")) return home() + file.slice(1);
  return file.startsWith("/") ? file : `${home()}/${file}`;
}

function clock(s) {
  s = Math.max(0, Math.floor(s));
  const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, x = String(s % 60).padStart(2, "0");
  return h ? `${h}:${String(m).padStart(2, "0")}:${x}` : `${m}:${x}`;
}

export default class VideoView extends View {
  init(_props, cx) {
    this.file = resolve(props()?.file);
    this.t = 0; // playhead, seconds
    this.playing = false;
    this.muted = Boolean(props()?.muted);
    this.rate = 1;
    this.segs = new Map(); // run index -> { state: "busy" | "ready" | "fail", count }
    this.focus = cx.focus_handle();
    cx.timer.every(150, () => {
      const pane = panes().find((p) => p.mod === "video" && (props()?.pane ? p.pane === props().pane : p.focused));
      const on = Boolean(pane?.focused);
      if (on && !this.paneFocused && !this.focus.is_focused()) this.focus.focus();
      this.paneFocused = on;
    });
    // `herdr-app do video.toggle` (or a keys.json binding): toggle, play, pause, mute, forward, back.
    cx.spawn(async (cx) => {
      for (;;) {
        const command = await nextCommand();
        ({ toggle: () => this.toggle(cx), play: () => this.play(cx), pause: () => this.pause(cx), mute: () => this.mute(cx), speed: () => this.speed(cx),
          forward: () => this.seek(this.now() + 5, cx), back: () => this.seek(this.now() - 5, cx) })[command]?.();
      }
    });
    this.error = this.file ? null : "No file given. Pass props: {file}.";
    if (!this.file || checking()) return;
    this.load(cx);
  }

  async close() {
    this.focus?.release();
    this.tick?.cancel();
    this.playing = false;
    this.token = (this.token ?? 0) + 1;
    await this.stopAudio();
    if (this.dir) await exec("rm", ["-rf", `${appHome()}/${this.dir}`]);
  }

  async tool(name) {
    for (const d of TOOLS) if ((await exec("test", ["-x", `${d}/${name}`])).code === 0) return `${d}/${name}`;
    return null;
  }

  load(cx) {
    cx.spawn(async (cx) => {
      [this.ffmpeg, this.ffprobe] = [await this.tool("ffmpeg"), await this.tool("ffprobe")];
      if (!this.ffmpeg || !this.ffprobe) { this.error = "Video preview needs ffmpeg: brew install ffmpeg"; cx.notify(); return; }
      const st = await exec("stat", ["-f", "%m %z", this.file]);
      if (st.code !== 0) { this.error = `File not found: ${this.file}`; cx.notify(); return; }
      const [mtime, bytes] = st.stdout.trim().split(" ").map(Number);
      const probe = await exec(this.ffprobe, ["-v", "error", "-show_entries", "format=duration:stream=codec_type,codec_name,width,height", "-of", "json", this.file]);
      let meta = null;
      try { meta = JSON.parse(probe.stdout); } catch {}
      const video = meta?.streams?.find((s) => s.codec_type === "video"), audio = meta?.streams?.find((s) => s.codec_type === "audio");
      this.duration = Number(meta?.format?.duration) || 0;
      if (!video || !this.duration) { this.error = `Not a playable video: ${probe.stderr.trim() || this.file}`; cx.notify(); return; }
      this.dims = { w: video.width, h: video.height };
      this.audio = audio ? { codec: audio.codec_name } : null;
      const size = bytes >= 1073741824 ? `${(bytes / 1073741824).toFixed(1)} GB` : bytes >= 1048576 ? `${(bytes / 1048576).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`;
      this.info = [`${video.width}×${video.height}`, clock(this.duration), size].join(" · ");
      // One folder per open viewer; leftovers from a crash go after a day.
      this.dir = `${CACHE}/${hash(this.file)}-${mtime}-${Math.random().toString(36).slice(2, 8)}`;
      const app = appHome();
      await exec("sh", ["-c", 'mkdir -p "$1/$2" && find "$1" -mindepth 1 -maxdepth 1 -type d -mmin +1440 -exec rm -rf {} +', "video", `${app}/${CACHE}`, this.dir.split("/").pop()]);
      cx.notify();
      this.pump(cx);
    });
  }

  // Frames for run k cover [k*SEG, (k+1)*SEG), named k_001.jpg, k_002.jpg, …
  frame(t) {
    const k = Math.floor(t / SEG), seg = this.segs.get(k);
    if (seg?.state !== "ready" || !seg.count) return null;
    const j = Math.min(seg.count, Math.floor((t - k * SEG) * FPS) + 1);
    return `${this.dir}/${k}_${String(j).padStart(3, "0")}.jpg`;
  }

  // Makes the next missing run around the playhead, one ffmpeg at a time.
  pump(cx) {
    if (this.busy || !this.dir) return;
    const at = Math.floor(this.t / SEG), last = Math.floor(Math.max(0, this.duration - 0.001) / SEG);
    let k = null;
    for (let i = at; i <= Math.min(last, at + AHEAD); i++) if (!this.segs.has(i)) { k = i; break; }
    if (k === null) return;
    this.busy = true;
    this.segs.set(k, { state: "busy" });
    const app = appHome();
    cx.spawn(async (cx) => {
      const r = await exec("sh", ["-c", '"$1" -v error -y -ss "$2" -t "$3" -i "$4" -an -vf "fps=$5,scale=\'min(1280,iw)\':-2" -q:v 4 "$6/$7_%03d.jpg" && ls "$6" | grep -c "^$7_"',
        "video", this.ffmpeg, String(k * SEG), String(SEG), this.file, String(FPS), `${app}/${this.dir}`, String(k)], { timeout: 60000 }).catch((e) => ({ code: 1, stderr: String(e) }));
      this.busy = false;
      if (!this.segs.has(k)) return; // the viewer moved on
      const count = Number(r.stdout?.trim()) || 0;
      this.segs.set(k, r.code === 0 && count ? { state: "ready", count } : { state: "fail" });
      if (r.code !== 0 && k === at && !this.frame(this.t)) this.error = `ffmpeg could not read this video: ${r.stderr?.trim().split("\n").pop()}`;
      this.trim(app);
      cx.notify();
      this.pump(cx);
    });
  }

  // Drops runs far from the playhead, on disk and in the map.
  trim(app) {
    const at = Math.floor(this.t / SEG);
    for (const [k, seg] of this.segs) {
      if (Math.abs(k - at) <= KEEP || seg.state === "busy") continue;
      this.segs.delete(k);
      exec("sh", ["-c", 'rm -f "$1/$2"_*.jpg', "video", `${app}/${this.dir}`, String(k)]);
    }
  }

  // ---- playback

  play(cx) {
    if (this.playing || !this.duration) return;
    if (this.t >= this.duration - 0.05) this.t = 0;
    this.playing = true;
    this.waiting = false;
    this.startClock(cx);
    this.tick = cx.timer.every(Math.round(1000 / FPS), (cx) => this.step(cx));
    cx.notify();
  }

  pause(cx) {
    if (!this.playing) return;
    this.t = this.now();
    this.playing = false;
    this.token = (this.token ?? 0) + 1;
    this.tick?.cancel(); this.tick = null;
    this.stopAudio();
    cx.notify();
  }

  toggle(cx) { this.playing ? this.pause(cx) : this.play(cx); }

  now() { return this.started ? Math.min(this.duration, this.started.t + (Date.now() - this.started.at) / 1000 * this.rate) : this.t; }

  // The clock starts with the sound, so both begin together.
  startClock(cx) {
    this.started = null;
    const from = this.t, token = (this.token = (this.token ?? 0) + 1);
    cx.spawn(async (cx) => {
      if (this.audio && !this.muted) await this.startAudio(from, token);
      if (token !== this.token || !this.playing) return;
      this.started = { at: Date.now(), t: from };
      cx.notify();
    });
  }

  step(cx) {
    if (!this.playing) return;
    if (this.waiting) { if (this.frame(this.t)) this.restart(cx); else this.pump(cx); return; }
    if (!this.started) return;
    const t = this.now();
    if (t >= this.duration - 0.001) { this.t = this.duration; this.pause(cx); return; }
    if (this.audioUntil && t >= this.audioUntil) { this.t = t; this.restart(cx); return; }
    if (!this.frame(t)) {
      // Frames aren't ready yet: hold here, silent, until they are.
      if (!this.waiting) { this.t = t; this.waiting = true; this.stopAudio(); this.started = null; }
      this.pump(cx);
      cx.notify();
      return;
    }
    this.t = t;
    this.pump(cx);
    cx.notify();
  }

  restart(cx) {
    this.waiting = false;
    this.stopAudio();
    if (this.playing) this.startClock(cx);
  }

  seek(t, cx) {
    this.t = Math.max(0, Math.min(this.duration, t));
    this.trim(appHome());
    if (this.playing) this.restart(cx);
    this.pump(cx);
    cx.notify();
  }

  // ---- sound: a cut of the track from the playhead, played by afplay

  // Each afplay plays a file in this viewer's folder, so stopping is a pkill on that
  // folder: overlapping seeks can't leave one running. A watchdog also stops it when
  // the file goes (the pane closed) or Herdr quits.
  async startAudio(from, token) {
    await this.stopAudio();
    const dir = `${appHome()}/${this.dir}`, out = `${dir}/sound-${token}.m4a`;
    const copy = ["aac", "alac"].includes(this.audio.codec);
    const cut = await exec("sh", ["-c",
      'rm -f "$6"/sound-*.m4a; "$1" -v error -y -ss "$2" -t "$3" -i "$4" -vn -map 0:a:0 ' + (copy ? "-c:a copy" : "-c:a aac -b:a 160k") + ' "$5"',
      "video", this.ffmpeg, String(from), String(AUDIO_CHUNK), this.file, out, dir], { timeout: 120000 }).catch(() => null);
    if (cut?.code !== 0 || token !== this.token || !this.playing || this.muted) return;
    await exec("sh", ["-c", '(afplay -r "$2" -q 1 "$1" & p=$!; while kill -0 $p 2>/dev/null; do { [ -f "$1" ] && pgrep -xq Herdr; } || kill $p; sleep 1; done) </dev/null >/dev/null 2>&1 &', "video", out, String(this.rate)]).catch(() => {});
    this.audioUntil = from + AUDIO_CHUNK;
  }

  async stopAudio() {
    this.audioUntil = null;
    if (this.dir) await exec("pkill", ["-f", `${appHome()}/${this.dir}/sound-`]).catch(() => {});
  }

  // 1× → 1.5× → 2× → 1×. Sound keeps its pitch (afplay's high-quality rate).
  speed(cx, rate) {
    const next = rate ?? RATES[(RATES.indexOf(this.rate) + 1) % RATES.length];
    if (this.playing) { this.t = this.now(); this.rate = next; this.restart(cx); }
    else this.rate = next;
    cx.notify();
  }

  mute(cx) {
    this.muted = !this.muted;
    if (this.playing) { this.t = this.now(); this.restart(cx); }
    cx.notify();
  }

  openExternally() { exec("open", [this.file]); }

  key(e, cx) {
    const k = e.keystroke;
    const act = {
      escape: () => { const pane = props()?.pane ?? panes().find((p) => p.mod === "video" && p.focused)?.pane; if (pane) run("pane.close", { pane }); },
      space: () => this.toggle(cx), k: () => this.toggle(cx),
      left: () => this.seek(this.now() - 5, cx), j: () => this.seek(this.now() - 5, cx),
      right: () => this.seek(this.now() + 5, cx), l: () => this.seek(this.now() + 5, cx),
      "shift-left": () => this.seek(this.now() - 1, cx), "shift-right": () => this.seek(this.now() + 1, cx),
      home: () => this.seek(0, cx), "0": () => this.seek(0, cx), m: () => this.mute(cx), s: () => this.speed(cx),
      "shift-.": () => this.speed(cx, RATES[Math.min(RATES.length - 1, RATES.indexOf(this.rate) + 1)]), ">": () => this.speed(cx, RATES[Math.min(RATES.length - 1, RATES.indexOf(this.rate) + 1)]),
      "shift-,": () => this.speed(cx, RATES[Math.max(0, RATES.indexOf(this.rate) - 1)]), "<": () => this.speed(cx, RATES[Math.max(0, RATES.indexOf(this.rate) - 1)]),
    }[k];
    if (act) { act(); cx.stop_propagation(); }
  }

  // ---- view

  // Scrubbing pauses, follows the pointer anywhere over the pane (not just the thin
  // bar), and resumes on release. Positions are window x against the bar's box, so
  // pressing on the knob or the fill measures the same as pressing on the track.
  barTime(x) {
    const b = this.barBox;
    if (!b?.width || !this.duration) return null;
    return Math.max(0, Math.min(1, (x - b.x) / b.width)) * this.duration;
  }

  scrubStart(e, cx) {
    this.focus.focus();
    const width = this.barW ?? e.bounds?.width;
    this.barBox = e.local_position && width ? { x: e.position.x - e.local_position.x, width } : e.bounds?.width ? e.bounds : null;
    const t = this.barTime(e.position.x);
    if (t === null) return;
    this.scrubbing = { resume: this.playing };
    if (this.playing) this.pause(cx);
    this.scrubTo(t, cx);
  }

  scrubTo(t, cx) {
    this.t = t;
    this.pump(cx);
    cx.notify();
  }

  scrubEnd(cx) {
    const s = this.scrubbing;
    if (!s) return;
    this.scrubbing = null;
    this.seek(this.t, cx);
    if (s.resume) this.play(cx);
  }

  controls(t) {
    const btn = (id, label, tip, onClick) => Button.new(`v-${id}`).h(24).min_w(28).px(8).flex().items_center().justify_center().rounded(4)
      .text_size(12).cursor_pointer().text_color(t.muted).hover((s) => s.bg(t.hover).text_color(t.foreground))
      .tooltip(tip).on_click((_e, cx) => { this.focus.focus(); onClick(cx); }).child(label);
    const frac = this.duration ? Math.min(1, this.t / this.duration) : 0;
    // barW is window px (what events and on_size_change report); drawing is in px / zoom.
    const W = (this.barW ?? 0) / (settings().zoom || 1);
    const ready = [...this.segs].filter(([, s]) => s.state === "ready").map(([k]) => k);
    const bar = div().id("v-bar").relative().flex_1().h(18).cursor_pointer().flex().items_center()
      .on_size_change((size, cx) => { if (size.width !== this.barW) { this.barW = size.width; cx.notify(); } })
      .on_mouse_down("left", (e, cx) => { this.scrubStart(e, cx); cx.stop_propagation(); })
      .child(div().relative().w_full().h(4).rounded(2).bg(t.border)
        .children(ready.map((k) => div().absolute().top(0).h(4).bg(t.hover).left(W * (k * SEG) / this.duration).w(W * SEG / this.duration)))
        .child(div().absolute().top(0).left(0).h(4).rounded(2).bg(t.accent ?? t.foreground).w(W * frac))
        .child(div().absolute().top(-4).size(12).rounded(6).bg(t.foreground).left(Math.max(0, W * frac - 6))));
    return h_flex().flex_none().h(40).px(10).gap(8).items_center().border_t(1).border_color(t.border).bg(t.chrome)
      .child(btn("play", this.playing ? "❚❚" : "▶", this.playing ? "Pause (space)" : "Play (space)", (cx) => this.toggle(cx)))
      .child(div().flex_none().text_size(11.5).text_color(t.muted).child(`${clock(this.t)} / ${clock(this.duration)}`))
      .child(bar)
      .child(btn("speed", `${this.rate}×`, "Speed: 1×, 1.5×, 2× (s, or < and >)", (cx) => this.speed(cx)))
      .when(Boolean(this.audio), (el) => el.child(btn("mute", this.muted ? "Sound off" : "Sound on", "Mute (m)", (cx) => this.mute(cx))));
  }

  body(t) {
    if (this.error) return div().p(20).text_size(13).text_color(t.dim).child(this.error);
    if (!this.dir) return div().p(20).text_size(13).text_color(t.dim).child("Loading…");
    const shown = this.frame(this.t) ?? this.lastFrame;
    if (shown) this.lastFrame = shown;
    // The next frames load out of sight so each one is decoded before its turn.
    const next = [1, 2, 3].map((i) => this.frame(this.t + i / FPS)).filter((f) => f && f !== shown);
    const status = this.waiting || (this.playing && !this.started) ? "Loading…" : !shown ? "Loading…" : null;
    return v_flex().id("v-area").relative().flex_1().min_h(0).min_w(0).overflow_hidden().items_center().justify_center().p(12)
      .on_mouse_down("left", (e, cx) => { this.focus.focus(); if (e.click_count === 1) this.toggle(cx); })
      .when(Boolean(shown), (el) => el.child(image(shown).max_w_full().max_h_full()))
      .children(next.map((f) => image(f).absolute().top(0).left(0).w(1).h(1).opacity(0)))
      .when(Boolean(status), (el) => el.child(div().absolute().bottom(16).px(10).py(4).rounded(6).bg(t.chrome).text_size(11.5).text_color(t.muted).child(status)));
  }

  render() {
    const t = theme();
    const name = this.file ? this.file.split("/").pop() : "";
    const openBtn = Button.new("v-open").h(22).px(8).flex().items_center().rounded(4).text_size(11.5).cursor_pointer()
      .text_color(t.muted).hover((s) => s.bg(t.hover).text_color(t.foreground)).tooltip("Open in the default app")
      .on_click(() => this.openExternally()).child("Open");
    return v_flex().id("video-root").size_full().min_h(0).bg(t.background).text_color(t.foreground)
      .track_focus(this.focus).on_key_down((e, cx) => this.key(e, cx))
      .on_mouse_down("left", () => this.focus.focus())
      .on_mouse_move((e, cx) => {
        if (!this.scrubbing) return;
        if (!e.pressed_button) { this.scrubEnd(cx); return; }
        const t = this.barTime(e.position.x);
        if (t !== null) this.scrubTo(t, cx);
      })
      .on_mouse_up("left", (_e, cx) => this.scrubEnd(cx))
      .child(h_flex().h(38).flex_none().px(14).gap(8).items_center().border_b(1).border_color(t.border)
        .child(div().flex_1().min_w(0).truncate().text_size(12).text_color(t.dim).child(name))
        .when(Boolean(this.info), (el) => el.child(div().flex_none().text_size(11.5).text_color(t.muted).child(this.info)))
        .when(Boolean(this.file), (el) => el.child(openBtn)))
      .child(this.body(t))
      .when(Boolean(this.duration && !this.error), (el) => el.child(this.controls(t)));
  }
}
