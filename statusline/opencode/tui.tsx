import { Plugin } from "@opencode/plugin/tui"
import { RGBA, TextAttributes } from "@opentui/core"
import { execFile } from "node:child_process"
import { basename, dirname } from "node:path"
import { createSignal } from "solid-js"

// ANSI palette slots from statusline/SPEC.md: cyan 36, green 32, yellow 33,
// orange 256-colour 208, red 31, magenta 35, grey 90, track 256-colour 238.
const CYAN = RGBA.fromIndex(6)
const GREEN = RGBA.fromIndex(2)
const YELLOW = RGBA.fromIndex(3)
const ORANGE = RGBA.fromIndex(208)
const RED = RGBA.fromIndex(1)
const MAGENTA = RGBA.fromIndex(5)
const GREY = RGBA.fromIndex(8)
const TRACK = RGBA.fromHex("#444444")

type Git = {
  repo: boolean
  branch: string
  dirty: boolean
  worktree: string
}

type Span = {
  text: string
  fg?: RGBA
  bg?: RGBA
  dim?: boolean
}

const NO_GIT: Git = { repo: false, branch: "", dirty: false, worktree: "" }

function run(args: string[], cwd: string) {
  return new Promise<string | undefined>((resolve) => {
    execFile(
      "git",
      ["-C", cwd, "--no-optional-locks", ...args],
      { cwd, timeout: 1000, maxBuffer: 1024 * 1024, windowsHide: true },
      (error, stdout) => resolve(error ? undefined : stdout),
    )
  })
}

async function readGit(directory: string): Promise<Git> {
  const head = await run(
    ["rev-parse", "--show-toplevel", "--git-dir", "--git-common-dir", "--abbrev-ref", "HEAD", "--short", "HEAD"],
    directory,
  )
  if (head === undefined) return NO_GIT

  const [root, gitDir, commonDir, ref, hash] = head.split("\n")
  if (!root || !gitDir || !commonDir || !ref || !hash) return NO_GIT

  const status = await run(["status", "--porcelain"], directory)

  return {
    repo: true,
    branch: ref === "HEAD" ? hash : ref,
    dirty: (status ?? "").trim().length > 0,
    worktree: gitDir === commonDir ? "" : basename(root),
  }
}

function folderName(directory: string, home: string) {
  if (directory === home) return "~/"
  if (directory === "/") return "/"

  if (directory.startsWith(home + "/")) {
    const rest = directory.slice(home.length + 1)
    if (!rest.includes("/")) return "~/" + rest
    return basename(dirname(directory)) + "/" + basename(directory)
  }

  const parent = dirname(directory)
  if (parent === "/") return "/" + basename(directory)
  return basename(parent) + "/" + basename(directory)
}

function level(percent: number) {
  if (percent >= 80) return RED
  if (percent >= 65) return ORANGE
  if (percent >= 50) return YELLOW
  return GREEN
}

function cells(percent: number) {
  const filled = Math.round(percent / 10)
  if (percent > 0 && filled === 0) return 1
  return Math.max(0, Math.min(10, filled))
}

function width(text: string) {
  return [...text].length
}

function total(spans: Span[]) {
  return spans.reduce((sum, span) => sum + width(span.text), 0)
}

export default Plugin.define({
  id: "rjv.statusline",
  async setup(context) {
    const location = context.location ?? context.data.location.default()
    const directory = location.directory
    const home = process.env.HOME ?? ""

    const [tick, setTick] = createSignal(0)
    const [git, setGit] = createSignal<Git>(NO_GIT)
    const [lineWidth, setLineWidth] = createSignal(0)

    await context.data.location.model.sync(location)

    const [activeSession, setActiveSession] = createSignal<string>()

    let syncing = false
    const syncSession = async () => {
      const route = context.ui.router.current()
      if (route.type !== "session") {
        setActiveSession(undefined)
        return
      }
      setActiveSession(route.sessionID)
      if (syncing) return
      syncing = true
      try {
        await context.data.session.message.sync(route.sessionID)
      } finally {
        syncing = false
      }
    }

    const refresh = async () => {
      setGit(await readGit(directory))
      await syncSession()
      setTick((value) => value + 1)
    }

    void refresh()
    const timer = setInterval(refresh, 3000)

    const read = (sessionID?: string) => {
      const repo = git()
      const folder = folderName(directory, home) + (repo.worktree ? "@" + repo.worktree : "")

      let model = ""
      let thinking = false
      let fast = false
      let percent = 0
      let hasContext = false

      if (sessionID) {
        const messages = context.data.session.message.list(sessionID)
        const last = messages
          .filter((message) => message.type === "assistant" && message.tokens)
          .sort((left, right) => right.time.created - left.time.created)[0]
        if (last?.type === "assistant") {
          const info = context.data.location.model
            .list(location)
            ?.find((item) => item.modelID === last.model.id && item.providerID === last.model.providerID)
          if (last.tokens && info?.limit.context) {
            const used =
              last.tokens.input +
              last.tokens.output +
              last.tokens.reasoning +
              last.tokens.cache.read +
              last.tokens.cache.write
            percent = Math.round((used / info.limit.context) * 100)
            percent = Math.max(0, Math.min(100, percent))
            hasContext = true
          }
        }
      }

      const current = context.ui.model.current()
      if (current) {
        const info = context.data.location.model
          .list(location)
          ?.find((item) => item.modelID === current.modelID && item.providerID === current.providerID)
        model = info?.name ?? current.modelID
        const selected = info?.variants.find((item) => item.id === current.variant)
        thinking =
          current.variant !== undefined &&
          current.variant !== "default" &&
          selected?.settings != null &&
          "reasoningEffort" in selected.settings
        fast = current.variant?.includes("fast") ?? false
      }

      const suffix = thinking && fast ? " (Thinking, Fast)" : thinking ? " (Thinking)" : fast ? " (Fast)" : ""
      return { folder, repo, model: model + suffix, hasContext, percent }
    }

    const Text = (props: { span: Span }) => (
      <text
        fg={props.span.fg}
        bg={props.span.bg}
        attributes={props.span.dim ? TextAttributes.DIM : undefined}
      >
        {props.span.text}
      </text>
    )

    const Line = (props: { sessionID?: string }) => {
      const data = () => {
        tick()
        return read(props.sessionID ?? activeSession())
      }

      const left = (): Span[] => {
        const value = data()
        const spans: Span[] = [{ text: value.folder, fg: CYAN }]
        if (value.repo.repo) {
          spans.push(
            { text: " · ", dim: true },
            { text: value.repo.branch, fg: CYAN },
            { text: " · ", dim: true },
            { text: value.repo.dirty ? "dirty" : "clean", fg: value.repo.dirty ? YELLOW : GREEN },
          )
        }
        return spans
      }

      const right = (): Span[] => {
        const value = data()
        const spans: Span[] = []
        if (value.hasContext) {
          const tone = level(value.percent)
          const filled = cells(value.percent)
          spans.push(
            { text: "ctx", fg: GREY },
            { text: " " },
            { text: " ".repeat(filled), bg: tone },
            { text: " ".repeat(10 - filled), bg: TRACK },
            { text: " " + value.percent + "%", fg: tone },
          )
        }
        if (value.model) {
          if (spans.length) spans.push({ text: "  " })
          spans.push({ text: value.model, fg: MAGENTA })
        }
        return spans
      }

      const fit = () => {
        const leftSpans = left()
        const rightSpans = right()
        const totalWidth = lineWidth()
        if (!totalWidth) return { left: leftSpans, right: rightSpans }

        const available = totalWidth - total(rightSpans) - 2
        const plain = leftSpans.map((span) => span.text).join("")
        if (width(plain) <= available) return { left: leftSpans, right: rightSpans }
        if (available < 8) return { left: [], right: rightSpans }

        const trimmed = "…" + plain.slice(-(available - 1))
        return { left: [{ text: trimmed, fg: CYAN }], right: rightSpans }
      }

      return (
        <box
          width="100%"
          height={1}
          flexDirection="row"
          justifyContent="space-between"
          ref={(element) => {
            setLineWidth(element.width)
            element.onSizeChange = () => setLineWidth(element.width)
          }}
        >
          <box flexDirection="row">
            {fit().left.map((span) => (
              <Text span={span} />
            ))}
          </box>
          <box flexDirection="row">
            {fit().right.map((span) => (
              <Text span={span} />
            ))}
          </box>
        </box>
      )
    }

    context.ui.slot({
      append: "app",
      render: () => <Line />,
    })

    return () => clearInterval(timer)
  },
})
