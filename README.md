# Domain Tools for WebMCP — the layer Shopify can't ship for you

Ready-made tools that let AI assistants answer product questions on a Shopify store, such as which tape to use or what hat size to buy. Live on tapegeeks.com and geartopdesign.com.

![An AI assistant on tapegeeks.com calls recommend_tape_for_use_case and gets a tape recommendation for plantar fasciitis](docs/screenshot.jpg)

*A live call to `recommend_tape_for_use_case` on tapegeeks.com. The store's own pop-up (bottom left) shows the same answer.*

**Live on two real stores:** [tapegeeks.com](https://tapegeeks.com) (kinesiology tape & sleep products) and [geartopdesign.com](https://geartopdesign.com) (UPF 50+ sun hats). Open ChatGPT's desktop browser or Chrome with WebMCP and `document.modelContext.getTools()` returns **15 tools on each** — Shopify's 10 defaults plus the 5 domain tools in this repo.

## The idea

Since Aug 5, 2026 every Shopify Liquid storefront ships WebMCP by default: catalog, cart, checkout, policies. That's the commodity layer — a million stores have identical tools. What an agent still can't do on a generic store is answer the questions a human clerk answers:

> *"I have plantar fasciitis and I sweat a lot — which tape, and precut or roll?"*
> *"What hat size for a 6-year-old?"*
> *"Will I pay duties shipping to the US?"*

This repo is the **differentiation layer**: small, read-only, data-driven domain tools registered alongside Shopify's defaults, plus the playbook for filling the knowledge layer that Shopify's own `search_shop_policies_and_faqs` tool reads.

## What's here

| Path | What it is |
|---|---|
| `tapegeeks/webmcp-tools.js` | 5 tools: `recommend_tape_for_use_case`, `find_taping_guide`, `size_breathe_plus`, `get_shipping_and_duties_info`, `get_wholesale_program_info`. Fetches its decision tables from `webmcp-data.json`. |
| `tapegeeks/webmcp-data.json` | The brain: products, 63 how-to guide URLs mapped per body area, shipping facts, wholesale tiers. **Edit data, not code.** |
| `geartop/webmcp-geartop.js` | Same pattern, self-contained (data inline): hat sizing by head circumference, UPF/sun-safety facts, kids guidance, shipping, care. |
| `geartop/ship-example.sh` | Ships the file into a live Shopify theme via the Assets API (theme lookup → upload → one loader line before `</body>` → verify). |
| `test/harness.js` | Node harness that stubs `document.modelContext` and exercises every tool — run `node test/harness.js`. |

## Design rules we follow (and recommend)

1. **Read-only only.** Shopify already ships cart/checkout/order tools and does them correctly. Duplicating writes is risk for zero gain.
2. **Descriptions are prompt engineering.** Every description says what the tool does, what it needs, **and when NOT to use it** ("Do NOT use for cart — use Shopify's update_cart"). This is what makes a model pick correctly from 15 tools.
3. **Tight schemas.** `enum` everywhere a value set is closed, `required`, `additionalProperties: false`.
4. **Feature-detect and vanish.** `document.modelContext` absent → the script is a no-op. Zero effect on non-agent browsers.
5. **One `AbortController` per tool group** — the current-draft lifetime pattern (`registerTool(tool, {signal})`, `abort()` to unregister).
6. **Update the DOM.** Tool results render an on-page panel so the human sees what their agent did (TapeGeeks version).
7. **Measure.** Every call fires a GA4 `webmcp_tool_call` event — server analytics can't see WebMCP calls.
8. **Return plain JSON.** Not the MCP `{content:[...]}` envelope — that's an MCP-server convention, not WebMCP.

## The knowledge layer (the non-obvious half)

Shopify's default `search_shop_policies_and_faqs` tool answers from the store's Q&A metaobjects (`shopify--qa-pair`). Most stores leave it nearly empty. We grew TapeGeeks from 7 → 77 answers and GearTOP from 0 → 45 in two days, at $0, by mining questions people actually ask:

1. **The Knowledge Base app's query log** — real unanswered shopper/agent questions
2. **Your own blog posts' FAQPage JSON-LD** — pre-approved answers, zero writing (we extracted 73)
3. **Google People-Also-Ask** (DataForSEO, ~1¢/keyword)
4. **Reddit** — the anxieties and objections worth pre-answering

Entries are created programmatically: `metaobjectCreate` with type `shopify--qa-pair` (fields `question`, `answer`). The type auto-provisions on first create.

## Two doors, one brain

TapeGeeks also runs a human-facing AI chat concierge ("Tappy" — a Storefront MCP client; proprietary, not in this repo). The WebMCP tools here are the second door into the same knowledge: humans get conversation, visiting agents get instant $0 tool calls — and both read the same `webmcp-data.json`. Update a price, a sizing rule or a shipping fact once, and the human door, the agent door and Shopify's FAQ tool all stay in sync. That's the pattern we'd encourage: encode the brain once, serve it through every interface.

## Install on your own Shopify store

1. Adapt `webmcp-data.json` (or the inline data) to your products, guides and policies.
2. Rename the tools for your domain — the value is *your* expertise encoded, not these five names.
3. Upload both files as theme assets and add before `</body>` in `layout/theme.liquid`:
   ```liquid
   <script>window.tgWebMCPConfig = { dataUrl: {{ 'webmcp-data.json' | asset_url | json }} };</script>
   <script src="{{ 'webmcp-tools.js' | asset_url }}" defer></script>
   ```
   (`geartop/ship-example.sh` automates this via the Admin API.)
4. Verify in Chrome (WebMCP flag or origin trial — Shopify already injects a token on Liquid storefronts): `await document.modelContext.getTools()`.

## Verify it live

```js
const mc = document.modelContext;
const tools = await mc.getTools();               // 15 on tapegeeks.com
const t = tools.find(x => x.name === 'recommend_tape_for_use_case');
await mc.executeTool(t, JSON.stringify({
  body_area: 'foot_heel', goal: 'support_and_pain_relief',
  condition: 'plantar fasciitis', sweat_or_water: true, experience: 'first_time'
}));
// → precut kinesiology tape + why + 4 taping-guide URLs, and an on-page panel
```

Built by [Greg Kowalczyk](https://gregkowalczyk.com) (TapeGeeks Inc. / GearTOP, Oakville, Canada). MIT licensed — take the pattern, ship your own clerk.
