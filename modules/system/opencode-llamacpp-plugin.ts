/**
 * Dynamic llama.cpp model discovery for OpenCode V2.
 *
 * Registers one OpenAI-compatible provider per configured endpoint and
 * populates its model inventory from the router's `/v1/models` response.
 * Nothing is hard-coded: context length, modalities, and model IDs all come
 * from live data so newly-dropped GGUFs appear (and stale ones disappear)
 * without a config edit.
 *
 * Deployed at /etc/opencode/llamacpp-plugin/index.ts by modules/system/opencode.nix.
 */
import { Model, Plugin, Provider } from "@opencode/plugin"

/** One provider to register: id/name/baseURL are injected per-host by Nix. */
interface LlamaProviderSpec {
  id: string
  name: string
  baseURL: string
}

/** Accepted media types; anything else an arch reports is filtered out. */
const MEDIA_TYPES = new Set(["text", "image"])

/**
 * The router's per-alias presets set the real context window in the launch
 * args (--ctx-size / -c); `context_length` is just the raw GGUF maximum.
 * Prefer the arg, fall back to the GGUF max, then to 32K.
 */
function contextLength(entry: any, fallback: number): number {
  const args = entry?.status?.args
  const flags = ["--ctx-size", "-c", "ctx-size"]
  if (Array.isArray(args)) {
    for (let i = 0; i < args.length - 1; i++) {
      if (flags.includes(args[i])) {
        const n = Number.parseInt(args[i + 1], 10)
        if (Number.isFinite(n) && n > 0) return n
      }
    }
  } else if (args && typeof args === "object") {
    for (const flag of flags) {
      const raw = args[flag]
      if (raw != null) {
        const n = Number.parseInt(String(raw), 10)
        if (Number.isFinite(n) && n > 0) return n
      }
    }
  }
  const cl = Number.parseInt(entry?.context_length, 10)
  return Number.isFinite(cl) && cl > 0 ? cl : fallback
}

/** Keep only provider-valid modalities, defaulting to text-only. */
function modalities(list: unknown): string[] {
  const out: string[] = []
  if (Array.isArray(list)) {
    for (const m of list) if (typeof m === "string" && MEDIA_TYPES.has(m)) out.push(m)
  }
  return out.length > 0 ? out : ["text"]
}

export default Plugin.define({
  id: "llamacpp.discovery",

  async setup(ctx) {
    const specs = (ctx.options.providers ?? []) as LlamaProviderSpec[]

    // Last-good inventory per provider id: on a transient/offline failure we
    // keep whatever we discovered before instead of dropping it.
    const inventory = new Map<
      string,
      { info: Provider.Info; models: Model.Info[] }
    >()

    let current: { info: Provider.Info; models: Model.Info[] }[] = []
    let serialized = ""

    // Register one transform up front; refresh() swaps `current` and calls
    // ctx.provider.reload() instead of stacking duplicate transforms.
    await ctx.provider.transform((editor) => {
      for (const p of current) editor.add(p)
    })

    const refresh = async (): Promise<void> => {
      for (const spec of specs) {
        try {
          // Short timeout so an unreachable endpoint never blocks startup.
          const ctrl = new AbortController()
          const timer = setTimeout(() => ctrl.abort(), 5_000)
          let models: Model.Info[] = []
          try {
            const res = await fetch(`${spec.baseURL}/models`, { signal: ctrl.signal })
            if (!res.ok) continue
            const json: any = await res.json()
            const data = Array.isArray(json?.data) ? json.data : []
            const providerID = Provider.ID.make(spec.id)

            models = data.map((entry: any): Model.Info => {
              const context = contextLength(entry, 32768)
              const base = Model.Info.default(providerID, Model.ID.make(entry.id))
              return {
                ...base,
                name: entry.id,
                capabilities: {
                  ...base.capabilities,
                  tools: true,
                  input: modalities(entry?.architecture?.input_modalities),
                  output: modalities(entry?.architecture?.output_modalities),
                },
                limit: {
                  context,
                  output: Math.min(16384, Math.floor(context / 4)),
                },
                compatibility: { reasoningField: "reasoning_content" },
                cost: [],
              }
            })
          } finally {
            clearTimeout(timer)
          }

          inventory.set(spec.id, {
            info: {
              ...Provider.Info.empty(Provider.ID.make(spec.id)),
              name: spec.name,
              activation: "enabled",
              package: "@opencode/ai/providers/openai-compatible",
              // 10 min header timeout for long cold prefills.
              settings: { baseURL: spec.baseURL, headerTimeout: 600000 },
            },
            models,
          })
        } catch {
          // Unreachable: keep last-good inventory and move on.
        }
      }

      // Rebuild in spec order and only reload when the inventory changed.
      const providers = specs
        .map((s) => inventory.get(s.id))
        .filter((p): p is NonNullable<typeof p> => p !== undefined)
      const next = JSON.stringify(providers)
      if (next === serialized) return
      serialized = next
      current = providers

      await ctx.provider.reload()
    }

    await refresh().catch(() => {})
    const timer = setInterval(() => void refresh().catch(() => {}), 60_000)
    return () => clearInterval(timer)
  },
})