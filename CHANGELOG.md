# Changelog

All notable changes to this project will be documented in this file.

## [0.8.1] - 2026-12-23

### Fixed
- The prompts list now shows and sorts by the updated timestamp when a new version changes only the content, model, or model parameters.

## [0.8.0] - 2026-10-22

### Changed
- An `llm` span that continues the trace's previous round stores only the messages that round added, plus `input_base_span_id` and `input_offset` in its metadata. Every round resends the whole conversation, so a turn's stored input grew with rounds × history; it is now about one copy. `LlmLogs::Span#full_input` rebuilds a round's full input, and the span page shows it. The trace page shows each round's new messages. Spans recorded before 0.8.0 keep their full input. Code that reads `span.input` of an `llm` span directly should read `span.full_input`.

### Added
- `LlmLogs::PurgeJob` deletes traces started more than `retention_days` ago, with their spans, and unlinks their batch requests. `retention_days` had no effect before; schedule the job from the host app.

### Fixed
- The trace page loads the span tree in one query instead of one query per span.
- The prompts index loads only each prompt's newest version, without its messages, instead of every version.
- Completing a trace totals its spans in one query instead of four.

## [0.7.1] - 2026-10-22

### Fixed
- Each rake task (`llm_logs:prompts:sync`) runs once. The engine loaded `lib/tasks/llm_logs.rake` from a `rake_tasks` block on top of Rails loading every engine `lib/tasks/*.rake` itself, so the task body ran twice per invocation.

## [0.7.0] - 2026-10-08

### Changed
- Requires ruby_llm 2.1 (runtime dependency `>= 2.1, < 3`).

### Removed
- `LlmLogs::RubyLLMPatches` and the `llm_logs.ruby_llm_patches` initializer. The fixes are upstream in ruby_llm 2.1: #1024 re-signs every Bedrock attempt and retries `Faraday::SSLError` (`BedrockSigV4`, `RetrySSLError`), #1025 sends `reasoning_config` to GPT and adaptive thinking to adaptive-only Claude (`ConverseReasoningConfig`, `ConverseClaudeAdaptiveThinking`), and ab4a4f06 replays reasoning only to the model that produced it (`ConverseForeignReasoning`, which #1026 had targeted). Two differences from the patches: a GPT id gets `reasoning_config` only when its registry entry publishes the schema (ruby_llm's registry does for GPT-6 Sol/Luna; the patch also matched GPT ids by name), and reasoning replays only to the exact producing model rather than to any model of its family.

## [0.6.0] - 2026-10-03

### Changed
- Runs on ruby_llm 2.0 (runtime dependency `>= 2.0, < 3`). Structured-output schemas are plain schema Hashes (Schematist replaced `RubyLLM::Schema`), and batch handlers receive a `LlmLogs::Batch::Adapters::Bedrock::Result`.
- `auto_instrument` now subscribes to ruby_llm's `chat.ruby_llm` and `tool_call.ruby_llm` notifications and records one `llm` span per provider round and one tool span per call, as siblings. This fixes the previous nested spans that lost the first round's tokens and double-counted the last round. Cache-write and thinking tokens go in span metadata. `TraceRecorder.compute_cost` prices through the ruby_llm 2.0 registry.
- Requires `RubyLLM.config.instrumenter` to be `ActiveSupport::Notifications`. The Railtie default sets it, and `LlmLogs::Instrumentation::RubyLlmChat.install!` sets it when unset.
- `batch_adapters` defaults to `{}`.

### Added
- `LlmLogs::RubyLLMPatches`, installed for ruby_llm >= 2.0.0 (with a warning from 2.1 on), backports of open upstream pull requests, each to be dropped once a ruby_llm release includes its PR (see the README):
  - `BedrockSigV4` re-signs every Bedrock attempt when it is sent, dropping a stale `X-Amz-Security-Token`, and `RetrySSLError` retries `Faraday::SSLError` (the same trade-off ruby_llm accepts for read timeouts; non-idempotent requests and streams that already delivered content are still not retried). Backport of [crmne/ruby_llm#1024](https://github.com/crmne/ruby_llm/pull/1024).
  - `ConverseReasoningConfig` sends a reasoning effort on Converse as the `reasoning_config` value to models whose Bedrock schema publishes that enum (GPT, Grok 4.6), `none` included. Backport of [crmne/ruby_llm#1025](https://github.com/crmne/ruby_llm/pull/1025), plus a fallback for OpenAI GPT ids the registry has no schema for (GPT-6 Sol/Luna, under any region prefix, including `in.`).
  - `ConverseForeignReasoning` replays a message's reasoning only to a model of the same family (anthropic, openai, or another vendor, judged by the message's producing model; an application inference profile names none), with a non-Anthropic target keeping only `redactedContent`. Backport of [crmne/ruby_llm#1026](https://github.com/crmne/ruby_llm/pull/1026), deliberately stricter than it for non-Anthropic targets.

### Fixed
- `LlmLogs::RubyLLMPatches::ConverseClaudeAdaptiveThinking` (backport of [crmne/ruby_llm#1025](https://github.com/crmne/ruby_llm/pull/1025)) sends adaptive-only Claude models on Bedrock Converse (Sonnet 5, Opus 4.7/4.8/5, Fable 5) `{thinking: {type: "adaptive"}, output_config: {effort:}}` instead of the fixed `reasoning_config` budget they reject, so every advertised effort (including `xhigh` and `max`) works, and `with_thinking(true)` or a `display` alone turns adaptive thinking on. Budget-style Claude, any budget, and other vendors are unchanged. Drop it when a ruby_llm release includes #1025.

### Removed
- The OpenAI Responses batch adapter, `LlmLogs.batch_provider`, and `config.batch_provider`. Batching runs on Bedrock only; `Batch.batch_provider_for` returns `:bedrock` or `nil`.

## [0.5.1] - 2026-09-23

### Fixed
- Preserve unavailable token measurements in span views and traces marked with `usage_missing` metadata; label subscription cost as unavailable rather than a measured zero.

## [0.5.0] - 2026-09-23

### Added
- SQLite support for prompt/version management, exact tag filtering, tracing, and the engine UI. Install migrations select adapter-compatible JSON types and indexes; PostgreSQL keeps JSONB and array tags.
- Ruby 4 and SQLite CI coverage, migration round-trip verification, and independent-connection prompt/trace write tests.

### Changed
- Provider batch execution explicitly requires PostgreSQL. SQLite reports batching unavailable and rejects enqueue, submission, reconciliation, and worker entry points before side effects.

## [0.4.1] - 2026-08-19

### Added
- The prompts index lists each prompt's current model, with its `reasoning_effort` as a
  badge beside it, so the models in use across every prompt can be read from one page
  instead of opening each prompt in turn.

### Fixed
- The prompts index no longer issues a `MAX(version_number)` query per row. It resolves the
  current version from the already eager-loaded `versions` association, which drops the
  index from 2N+ queries to a constant 3.

## [0.4.0] - 2026-08-18

### Added
- First-class `reasoning_effort` support for prompts. The admin prompt form now offers an
  effort select alongside temperature and max_tokens, so it can be set without editing a
  prompt `.md` and re-syncing. Values are validated on `PromptVersion` against the new
  `LlmLogs.reasoning_effort_options` setting (default `%w[none low medium high xhigh max]`),
  which also guards the `PromptSyncer` and console paths. Blank stores nothing so the
  model default applies.
- `Batch.enqueue` accepts `reasoning_effort:`, carried in the request payload and emitted by
  both adapters: `reasoning: {effort:}` for the OpenAI Responses API (the Chat Completions
  spelling `reasoning_effort` is ignored there), and Anthropic adaptive thinking
  (`thinking: {type: "adaptive"}` + `output_config.effort`) for Bedrock. Without this a
  reasoning effort set on a prompt was silently dropped for anything that batches.

### Fixed
- Bedrock batch adapter now carries `temperature` into the manifest. `Batch.enqueue` has
  accepted it since 0.3.0 and the OpenAI adapter emitted it, but the Bedrock adapter built
  its body without it, so the value was silently dropped.

### Changed
- Prompt detail page: "Model Parameters" moves from the bottom of the main column into
  the sidebar, directly under "Version History", keeping the main column to prompt content.
- `PromptsController#create` / `#update` now wrap the prompt and its version in a
  transaction, so a version that fails validation can no longer leave an orphan prompt
  behind. Version-level errors render on the form instead of raising.

## [0.3.1] - 2026-07-15

### Fixed
- Batches dashboard: label the batch-id column generically ("Batch ID" instead of "OpenAI
  Batch") and show the provider-neutral `provider_batch_id`. On the show page, drop the
  redundant/legacy "OpenAI:" line (it duplicated the id for OpenAI batches and rendered
  blank for Bedrock).

## [0.3.0] - 2026-07-14

### Added
- AWS Bedrock Batch API support via a provider-adapter seam. `LlmLogs::Batch::Adapters::Bedrock`
  writes a JSONL manifest to S3, starts a `CreateModelInvocationJob`, polls it, and reads the
  output JSONL back. Configure via `LlmLogs.configuration.bedrock_batch` and
  `LlmLogs.register_batch_adapter(:bedrock, …)`.
- Provider-neutral batch columns `provider_batch_id` / `provider_metadata` (migration 009).
- `LlmLogs::Batch.batch_provider_for` / `min_records_for` — per-model provider resolution and
  the Bedrock minimum-records floor.

### Changed
- `Submitter` / `Reconciler` / `TraceRecorder` / `PollJob` route provider-specific work through
  the resolved adapter instead of calling `RubyLLM.batch` directly. The OpenAI path is unchanged.

## [0.2.6] - 2026-06-30

### Fixed
- `LlmLogs::Batch.batchable?` now checks whether the configured `batch_provider`
  can actually serve the given model, instead of returning `true` for every model
  whenever batching was enabled. Models that don't resolve under `batch_provider`
  (e.g. AWS Bedrock / Anthropic models) are now reported as not batchable, so
  callers run them synchronously rather than enqueueing work that would fail at
  submit time.

## [0.2.5] - 2026-06-15

### Changed
- Replaced the `traces_page_size` option (added in 0.2.4) with a single `page_size`
  option that controls rows per page on **all** index pages — traces, batches, batch
  requests, and prompts. Defaults to 50. The previously distinct per-page sizes (batch
  requests 100, prompts 25) now follow this single value.

## [0.2.4] - 2026-06-15

### Added
- `traces_page_size` configuration option to control how many rows the traces index
  shows per page (defaults to 50, the previous hard-coded value).

## [0.2.3] - 2026-06-13

### Added
- Traces index links each batched trace to its batch. When a trace was produced by a
  batch request, a small `#<batch id>` link appears next to the trace name so you can
  jump straight to the batch and see its sibling traces.
- Batches index shows a leading `ID` column (`#<batch id>`) so the `#<batch id>` link
  on the traces index can be matched back to a row in the batches list.
- Traces index shows a leading `ID` column (`#<trace id>`) linking to the trace.
- Batch detail page links each request to its trace by id (`#<trace id>`) instead of a
  generic "trace" label, matching the `#<id>` link style used across the dashboard.

## [0.2.2] - 2026-06-11

### Added
- OpenAI Responses Batch API support: requests are persisted, grouped into provider
  batches, submitted, reconciled, and recorded as a trace per request — so batched work
  appears in the dashboard alongside synchronous calls. Roughly half the cost when
  latency doesn't matter.
- Purpose-based result handlers: register one handler per purpose to route each result
  (and failure) into your app. A request is marked succeeded only after its handler
  completes, so failures stay visible instead of being silently lost.
- Background flush and poll jobs with race-safe request claiming (`FOR UPDATE SKIP
  LOCKED`) and recovery of requests stranded by an interrupted submission.
- Batches dashboard for browsing batches and per-request results, tokens, metadata, and
  linked traces.
- Batch configuration options (`batch_enabled`, `batch_provider`).

### Changed
- Trace names identify the operation consistently across synchronous and batch
  execution, with execution mode recorded in trace metadata.
- Trace detail pages show the LLM model as a summary card; it was previously visible
  only by opening an individual span.
- Pinned the `ruby_llm` development dependency to `~> 1.16`.

### Fixed
- Structured (schema) LLM responses are stored and displayed as JSON instead of Ruby
  inspect syntax (`"key" => "value"`), which previously rendered as an escaped,
  unparseable blob in the dashboard.

## [0.1.6] - 2026-06-04

### Fixed
- Prompt message rendering no longer hides custom tags. `render_markdown` escapes
  `&`/`<`/`>` before Markdown so prompt delimiters such as `<user_request>` show as
  visible text on the prompt and version detail pages, instead of being parsed as
  unknown HTML and stripped by the sanitizer. Standard Markdown (headings, bold,
  lists, tables, code) still renders.

## [0.1.5] - 2026-06-03

### Fixed
- Trace/span context now propagates into child fibers. It is stored in `Fiber[]`
  (inherited by child fibers) instead of `Thread.current[:key]` (fiber-local and
  *not* inherited). Tracing driven inside a fiber scheduler such as
  socketry/async no longer loses the active trace, which previously caused
  `start_span` to spawn orphan `auto:*` traces and split parent/child spans
  across separate traces.

## [0.1.4] - 2026-04-22

### Added
- Sortable columns (Name, Slug, Updated) on the `/llm_logs/prompts` index with a default sort by name ascending.
- `AGENTS.md` with contribution rules for AI agents working on the gem.

## [0.1.3] - 2026-04-22

### Added
- `tags` array column on prompts with GIN index and `with_tag` / `with_any_tag` scopes.
- Tag filter on the `/llm_logs/prompts` index and comma-separated tag input in the form.
- `LlmLogs::PromptSyncer` service and `llm_logs:prompts:sync` rake task for syncing prompts from a configured source directory.
- `LlmLogs::Configuration` with `prompts_source_path` and `prompt_subfolders` (defaults to `skills`, `fragments`, `templates`).
- Markdown rendering for prompt messages on prompt detail and version detail pages.

### Changed
- SDK usage examples on prompt detail pages are collapsed by default and can be expanded inline.
- Configuration now uses a single `LlmLogs.setup` block for core logging settings and prompt sync settings.

## [0.1.2] - 2026-04-11

### Changed
- Simplified the installation instructions to use `gem "llm_logs"` now that the gem is published on RubyGems.

## [0.1.1] - 2026-04-10

### Added
- GitHub Actions workflow that runs the full RSpec suite on pull requests and pushes to `main`.

### Changed
- CI now runs the PostgreSQL-backed test setup with an explicit `DATABASE_URL` and a job timeout for more reliable automated test runs.

## [0.1.0] - 2026-04-10

### Added
- Initial release of the `llm_logs` mountable Rails engine for tracing `ruby_llm` calls and browsing logs through a built-in web UI.
- Prompt management with Mustache-based templates, versioned prompt content, prompt history views, and rollback support.
- Prompt version controls, including compare, restore, delete protections, and trace-to-version links in the UI.

### Changed
- Improved trace and prompt browsing with pagination, cached token display, clearer token breakdowns, and general UI navigation polish.
- Tightened gem metadata for release readiness, including homepage and source links plus a Rails `~> 8.0` dependency.

### Fixed
- Improved initial release quality with fixes for tool I/O capture, token capture on errored spans, inline validation errors, Turbo confirm support, JSON/span rendering, and prompt diff behavior.
