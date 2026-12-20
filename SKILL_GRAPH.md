# SKILL GRAPH - AI Agent 技能索引

> **用途**：AI 在会话开始时扫描本文件，识别可用技能并按需加载（AGENTS.md §7 要求先列同类技能再选择）。
> **维护**：新增 / 删除 / 修改技能后必须同步本文件——**本文件只列实际存在的技能**，不留幽灵条目。
> **位置**：项目根目录，与 `AGENTS.md` 同级。
> **来源**：本机 magpie 技能库 `~/.config/magpie/library/skills/`（实测 646 个 SKILL.md，其中 639 个带 frontmatter name），加用户技能 1 个，去重后 **640**。

## 技能发现机制（本机实测）

| 来源 | 路径 | 实测数量 | 说明 |
|---|---|---|---|
| magpie 技能库 | `~/.config/magpie/library/skills/<name>/SKILL.md` | 639 | **当前唯一技能来源**（含 24 个嵌套子目录树） |
| 用户技能 | `~/.agents/skills/` | 1 | AGENTS.md §7 保护，只在用户明确要求时创建 |
| opencode 技能 | `~/.config/opencode/skills/` | 0 | 目录存在但无 SKILL.md |
| 托管技能 | `~/.omp/agent/managed-skills/` | 0 | 由 `manage_skill` 工具创建 |
| 项目技能 | `<repo>/.agents/skills/` | 0 | **本项目无**（AGENTS.md §7 保护） |

## 使用约定

- 选技能前先在本文件列全该类候选，再加载；用户指令 > 技能指引 > 默认行为。
- 技能描述取自各自的 `SKILL.md` 前言 `description`，不编造。
- 新增/删除技能后同轮重跑测绘并更新本文件；条目必须与文件系统一一对应。

## Agent & AI tooling（76）

| 技能 | 说明 |
|---|---|
| `Monday.com Automation` | Automate Monday.com workflows, board management, team collaboration, and cross-board integrations version: 1.0.0 author: Claude Office Skills category… |
| `ai-agent-builder` | "Build AI agents with tools, memory, and multi-step reasoning - ChatGPT, Claude, Gemini integration patterns" version: "1.0.0" author: claude-office-skills… |
| `airtable-automation` | "Airtable database automation - views, automations, integrations, and workflow triggers" version: "1.0.0" author: claude-office-skills license: MIT category… |
| `apple-shortcuts-integration` | Create and trigger Apple Shortcuts for iOS/macOS automation and cross-platform workflows version: 1.0.0 author: Claude Office Skills category: automation tags… |
| `applicant-screening` | "Screen job applications against requirements and score candidates" version: "1.0" author: claude-office-skills license: MIT # Categorization category: hr… |
| `asana-automation` | Automate Asana project management workflows, task tracking, team collaboration, and reporting version: 1.0.0 author: Claude Office Skills category… |
| `ask-emil` | Ask which skill or flow fits your situation. A router over the skills in this repo. disable-model-invocation: true |
| `ask-matt` | Ask which skill or flow fits your situation. A router over the skills in this repo. disable-model-invocation: true |
| `autoskill` | Analyzes user-requested Screenpipe history windows to detect repeated research workflows, match existing scientific skills, and stage new skill drafts or… |
| `calendar-automation` | "Google Calendar and Outlook automation - scheduling optimization, meeting workflows, time blocking, and Slack/Sheets integration" version: "1.0.0" author… |
| `claude-handoff` | Hand the current conversation off to a fresh background agent that picks up the work immediately. argument-hint: "What will the next session be used for?"… |
| `cli-anything-dify-workflow` | Wrapper for the Dify workflow DSL CLI. Create, inspect, validate, edit, and export Dify workflow files through a CLI-Anything harness. |
| `cli-anything-joplin` | "Command-line interface for Joplin workflows using the real joplin terminal backend" |
| `cli-anything-macrocli` | > Use when the agent wants to define, list, inspect, or execute GUI macros via the MacroCLI CLI. Macros are parameterized, CLI-callable workflows — the agent… |
| `cli-anything-n8n` | >- Command-line interface for n8n workflow automation platform. Manages workflows, executions, credentials, variables, and tags. Based on n8n Public API v1.1.1… |
| `cli-anything-ollama` | >- Command-line interface for Ollama - Local LLM inference and model management via Ollama REST API. Designed for AI agents and power users who need to manage… |
| `cli-anything-safari` | >- Safari browser automation CLI on macOS via safari-mcp. Controls real Safari (native, keeps logins) by wrapping the safari-mcp MCP server. Every one of the… |
| `clickup-automation` | Automate ClickUp workspace management, task workflows, time tracking, and team productivity version: 1.0.0 author: Claude Office Skills category… |
| `contract-template` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: template tags: - contract - template - legal - accord department: Legal… |
| `cover-letter` | ">" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization category: hr tags: - cover-letter - job-application - writing… |
| `crm-automation` | "CRM workflow automation for HubSpot, Salesforce, Pipedrive - lead management, deal tracking, and multi-CRM synchronization" version: "1.0.0" author… |
| `devops-automation` | "DevOps and IT Ops automation - CI/CD, monitoring, incident management, and infrastructure workflows" version: "1.0.0" author: claude-office-skills license… |
| `discord-bot` | "Discord bot development - community management, moderation, notifications, and AI integration" version: "1.0.0" author: claude-office-skills license: MIT… |
| `excel-automation` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: spreadsheet tags: - excel - automation - macro - workflow department… |
| `find-skills` | Helps users discover and install agent skills. Use when the user asks to find or install a skill, or asks whether one exists for a task. Skip ordinary how-to… |
| `gmail-workflows` | "Automate Gmail with intelligent workflows - attachment management, email organization, auto-archiving, and Google Drive integration" version: "1.0.0" author… |
| `health` | "Audits or prunes agent config, instruction drift, hooks or MCP, and AI maintainability. Use when Claude, Codex, or Pi setup looks wrong or guidance needs… |
| `home-assistant-automation` | Automate smart home devices and create intelligent home automation workflows with Home Assistant version: 1.0.0 author: Claude Office Skills category… |
| `hr-automation` | "HR workflow automation - recruiting, onboarding, employee management, and offboarding processes" version: "1.0.0" author: claude-office-skills license: MIT… |
| `invoice-automation` | Automate invoice generation, sending, tracking, and payment reconciliation across accounting platforms version: 1.0.0 author: Claude Office Skills category… |
| `invoice-organizer` | "Organize, categorize, and track invoices and receipts" version: "1.0" author: claude-office-skills license: MIT # Categorization category: finance tags: -… |
| `job-description-generator` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: hr tags: - job-description - hiring - recruitment department: HR # AI… |
| `lead-qualification` | "Score and qualify leads based on criteria and fit" version: "1.0" author: claude-office-skills license: MIT # Categorization category: sales tags: - lead -… |
| `linear-automation` | Automate Linear issue tracking, cycle planning, roadmap management, and engineering workflows version: 1.0.0 author: Claude Office Skills category… |
| `linkedin-automation` | Automate LinkedIn marketing, lead generation, content publishing, and professional networking version: 1.0.0 author: Claude Office Skills category… |
| `loop-me` | Grill me about specs for the workflows I want to build, within this workspace. disable-model-invocation: true argument-hint: "A workflow to design, or nothing… |
| `magpie-api` | "Read magpie's (usemagpie.ai) own HTTP API from an agent — what is left of every subscription, coding plan and key balance (GET /v1/magpie/quotas), the models… |
| `magpie-quota` | Check how much is left of the user's AI subscriptions, coding plans and API key balances through magpie (usemagpie.ai) — each usage window's percent used and… |
| `magpie-sessions` | Search what was said in every agent's sessions on this computer through magpie (usemagpie.ai) — Claude Code's, Codex's, OpenCode's, Gemini CLI's and the… |
| `magpie-setup` | Set up and manage magpie (usemagpie.ai) for what the user wants through its `magpie` command — add a vendor's API key or a subscription, point Claude Code… |
| `matplotlib` | Creates and customizes scientific plots with Matplotlib. Used for fine-grained control over plot elements, novel plot types, and scientific workflows. Export… |
| `mcp-builder` | Build high-quality MCP (Model Context Protocol) servers that let LLMs interact with external services through well-designed tools. Use when creating MCP… |
| `mcp-hub` | "Access 1200+ AI Agent tools via Model Context Protocol (MCP)" version: "1.0" author: claude-office-skills license: MIT # Categorization category: workflow… |
| `md-to-office` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: conversion tags: - markdown - conversion - office - pandoc department… |
| `microsoft-teams-automation` | Automate Microsoft Teams messaging, meetings, channels, and workflow integrations version: 1.0.0 author: Claude Office Skills category: communication tags: -… |
| `n8n-workflow` | "Automate document workflows with n8n - 7800+ workflow templates" version: "1.0" author: claude-office-skills license: MIT # Categorization category: workflow… |
| `nda-generator` | ">" version: "1.0.0" author: claude-office-skills license: MIT # Categorization category: legal tags: - nda - contract - generator - legal department: Legal #… |
| `notion-automation` | "Notion database automation - sync, templates, workflows, and cross-platform integrations" version: "1.0.0" author: claude-office-skills license: MIT category… |
| `obsidian-automation` | Automate Obsidian knowledge management, note linking, and personal knowledge base workflows version: 1.0.0 author: Claude Office Skills category: productivity… |
| `offer-letter-generator` | "Create formal employment offer letters with compensation and terms" version: "1.0" author: claude-office-skills license: MIT # Categorization category: hr… |
| `office-mcp` | "MCP server with 39 tools for Word, Excel, PowerPoint, PDF, OCR operations" version: "2.1" author: claude-office-skills license: MIT # Categorization category… |
| `office-to-md` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: conversion tags: - office - markdown - conversion - markitdown… |
| `pipedrive-automation` | Automate Pipedrive CRM workflows including deal management, pipeline tracking, and sales reporting version: 1.0.0 author: Claude Office Skills category: crm… |
| `podcast-automation` | Automate podcast production workflows including recording, editing, publishing, and distribution version: 1.0.0 author: Claude Office Skills category… |
| `quickbooks-automation` | Automate QuickBooks accounting workflows including invoicing, expenses, reporting, and bank reconciliation version: 1.0.0 author: Claude Office Skills… |
| `resume-tailor` | ">" version: "1.0.0" author: claude-office-skills license: MIT # Categorization category: hr tags: - resume - cv - job-application - career department… |
| `rpi` | Only use when the user explicitly invokes this skill by name. |
| `setup-matt-pocock-skills` | "Configure this repo for the engineering skills: set up its issue tracker, triage label vocabulary, and domain doc layout. Run once before first use of the… |
| `shopify-automation` | "Shopify e-commerce automation - inventory management, order processing, customer workflows, and analytics" version: "1.0.0" author: claude-office-skills… |
| `skill-name` | > A clear, concise description of what this skill does (1-2 sentences). Focus on the VALUE it provides to the user. version: 1.0.0 author: claude-office-skills… |
| `smart-ocr` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: parsing tags: - ocr - extraction - multilingual - paddleocr department… |
| `spotify-automation` | Automate Spotify music playback, playlist management, and audio analysis workflows version: 1.0.0 author: Claude Office Skills category: media tags: - spotify… |
| `table-extractor` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: parsing tags: - table - extraction - pdf - camelot department: All # AI… |
| `taste-style-space` | Frame architecture, venues and routes in Taste Skill. |
| `taste-style-type` | Use for type directions in Taste Skill and pages led by lettering. |
| `teach` | Teach the user a new skill or concept, within this workspace. disable-model-invocation: true argument-hint: "What would you like to learn about?" |
| `telegram-bot` | "Telegram bot development - chatbots, notifications, AI assistants, and group automation" version: "1.0.0" author: claude-office-skills license: MIT category… |
| `trello-automation` | Automate Trello board management, card workflows, power-ups, and team collaboration version: 1.0.0 author: Claude Office Skills category: project-management… |
| `twilio-sms-automation` | Automate SMS communications, two-way messaging, notifications, and voice workflows with Twilio version: 1.0.0 author: Claude Office Skills category… |
| `twitter-x-automation` | Automate Twitter/X social media workflows including posting, engagement, analytics, and audience growth version: 1.0.0 author: Claude Office Skills category… |
| `using-agent-skills` | Discovers and invokes agent skills. Use when starting a session, or when you need to decide which skill or workflow applies to the piece of work at hand. This… |
| `weather-automation` | Automate weather-based workflows, forecasts, alerts, and location-aware notifications version: 1.0.0 author: Claude Office Skills category: utilities tags: -… |
| `whatsapp-automation` | "WhatsApp Business automation - customer support, notifications, chatbots, and broadcast messaging" version: "1.0.0" author: claude-office-skills license: MIT… |
| `woocommerce-automation` | Automate WooCommerce e-commerce operations including orders, inventory, customers, and marketing version: 1.0.0 author: Claude Office Skills category… |
| `writing-for-agents` | Writing documents for agents. Use when creating or editing skills, or modifying AGENTS.md or CLAUDE.md. |
| `youtube-automation` | Automate YouTube content workflows including video management, analytics, scheduling, and channel optimization version: 1.0.0 author: Claude Office Skills… |

## Browser & automation（27）

| 技能 | 说明 |
|---|---|
| `agent-browser` | Browser automation CLI for AI agents. Use when the user needs to interact with websites, including navigating pages, filling forms, clicking buttons, taking… |
| `ai-chat-browser` | Use when the user wants to communicate with Gemini or Perplexity via browser automation — sending messages, switching models, extracting responses, or… |
| `browse` | \| Drive a real browser via Aside: open pages, click flows, take screenshots, check console. Reads page state and verifies console errors. Use when asked to… |
| `browser-automation` | Automate web browser interactions, scraping, testing, and workflow automation with Puppeteer/Playwright version: 1.0.0 author: Claude Office Skills category… |
| `browser-harness` | "Control a real browser via CDP: clicking, typing, navigation, logged-in sessions, JS-rendered or bot-protected pages. Not for plain HTTP fetches of public… |
| `browser-use` | "Direct browser control via CDP for web interaction: automation, scraping, testing, screenshots, and site/app work. Also covers hosted cloud browsers for AI… |
| `chat-with-pdf` | "Answer questions about PDF content, summarize, and extract information" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `chrome-devtools` | Uses Chrome DevTools via MCP for efficient debugging, troubleshooting and browser automation. Use when debugging web pages, automating browser interactions… |
| `chrome-devtools-cli` | Use this skill to write shell scripts or run shell commands to automate tasks in the browser or otherwise use Chrome DevTools via CLI. |
| `cli-anything-browser` | "Browser automation CLI using DOMShell MCP server. Maps Chrome's Accessibility Tree to a virtual filesystem for agent-native navigation." |
| `cli-anything-notebooklm` | Experimental NotebookLM harness for listing notebooks, managing sources, asking questions, generating artifacts, and downloading outputs through an installed… |
| `fictiv` | Operates Fictiv (app.fictiv.com), the on-demand manufacturing platform, end to end in the user's browser. Covers uploading CAD parts, configuring process… |
| `gget` | "Queries 20+ bioinformatics resources through CLI/Python. Supports quick lookups of gene info, BLAST/BLAT, viral sequence downloads, PDB/mmCIF structures, G2P… |
| `interrupt-ui` | Make every animation interruptible — interrupt each one halfway, find the ones that jump, restart, ignore clicks, or block the page, and fix the cause. Use… |
| `nature-downloader` | Use when a user needs lawful academic full text, CNKI institutional access, English OA retrieval, publisher API access, institutional browser fallback, or… |
| `nature-paper-trans` | 将英文论文 PDF 的指定页面或全文逐页翻译为简体中文图片型 PDF，尽量保留原文的版式、分栏、图表和公式；最终仅交付中文 PDF。用于论文阅读翻译，不用于可编辑 Word 重建或逐字审校。 |
| `opencli-usage` | Discover and invoke OpenCLI capabilities for websites and Chrome. Find commands, inspect schemas, interpret results and choose browser or adapter tools… |
| `pdf-compress` | "Reduce PDF file size while maintaining acceptable quality" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: - pdf… |
| `pdf-converter` | "Convert PDF files to and from Word, Excel, Image, and other formats" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf… |
| `pdf-extraction` | "Extract text, tables, and metadata from PDFs using pdfplumber" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: -… |
| `pdf-form-filler` | "Fill out PDF forms programmatically and extract form data" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: - pdf… |
| `pdf-merge-split` | "Combine multiple PDFs or split into separate files" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: - pdf -… |
| `pdf-ocr-extraction` | "Extract text from scanned PDFs using optical character recognition" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf… |
| `pdf-watermark` | "Add watermarks, page numbers, headers, and footers to PDFs" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: -… |
| `remote-browser` | Controls an isolated Browser Use Cloud browser from a sandboxed machine with the current Browser Use CLI. allowed-tools: Bash(browser-use:*) |
| `transformers` | Hugging Face Transformers for loading Hub models, running pipeline inference, text generation, and Trainer fine-tuning on NLP, vision, audio, and multimodal… |
| `user-chrome-tabs` | Drive the user's real Chrome on this macOS machine without hijacking, mutating or leaving behind their tabs. Use this before ANY browser automation here, and… |

## Code & engineering（298）

| 技能 | 说明 |
|---|---|
| `a11y-debugging` | Uses Chrome DevTools MCP for accessibility (a11y) debugging and auditing based on web.dev guidelines. Use when testing semantic HTML, ARIA labels, focus… |
| `adaptyv` | Uses the Adaptyv Bio Foundry API and Python SDK to design protein characterization experiments, estimate costs, submit sequences, monitor laboratory progress… |
| `ai-slides` | "Generate complete presentations with AI - from outline to polished slides" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `alphagenome` | "Looks up precomputed AlphaGenome Atlas effects for any GRCh38 single-nucleotide variant (AVI score with Phred and 18 SHAP feature attributions, plus raw and… |
| `amazon-seller` | Automate Amazon seller operations including inventory, orders, pricing, and advertising management version: 1.0.0 author: Claude Office Skills category… |
| `animate` | Build an animation from scratch, making the decisions in the order that determines whether it feels right — should it animate at all, what purpose, which tool… |
| `animate-expo` | Build animations in React Native and Expo, making the decisions in the order that determines whether they feel right — should it animate, which thread it runs… |
| `animation-performance` | Keep web animations inside the frame budget — animate composite-only properties, keep motion off the main thread when the page is busy, and find the cause when… |
| `api-and-interface-design` | Guides stable API and interface design. Use when designing APIs, module boundaries, or any public interface. Use when creating REST or GraphQL endpoints… |
| `apple-design` | Apple's approach to interface design and fluid, physical motion, translated for the web. Use when building or reviewing gesture-driven UI, spring animations… |
| `arboreto` | Infers candidate gene regulatory networks from bulk or single-cell expression data using AertsLab Arboreto GRNBoost2 and GENIE3. Use for transcription… |
| `archify-pr` | "Explain git branch changes, diffs, GitHub pull requests and GitLab merge requests with architecture, workflow, sequence, ERD or lifecycle diagrams. Offer… |
| `archify-review` | Review Archify issues, PRs, or code through value, cost, and impact to support evidence-based maintenance decisions. Use for issue triage, change reviews, and… |
| `ask-sonner` | Guide to Sonner, the React toast library — install and wire up the Toaster, pick the right toast() call, promise and loading toasts, updating, dismissing and… |
| `astropy` | Core Python library for astronomy and astrophysics workflows that need Astropy APIs, including units/quantities, coordinates, FITS I/O, tables, time systems… |
| `autoplan` | Auto-review pipeline for feature plans/RFCs before coding: CEO, design, eng, DX (for PR code diffs, use /review). Runs… |
| `batch-convert` | "Batch convert documents between multiple formats using a unified pipeline" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `batch-processor` | "Process multiple documents in bulk with parallel execution" version: "1.0" author: claude-office-skills license: MIT # Categorization category: workflow tags… |
| `beautify-github-readme` | Redesign GitHub README homepages or create project-native pure SVG, hybrid SVG-composed PNG/WebP, and opt-in animated GIF assets. Use when a user asks to… |
| `benchling-integration` | Benchling Python SDK and REST API integration for registry entities, inventory, ELN entries, workflows, Benchling Apps, and Data Warehouse queries. Use when… |
| `biopython` | Provides Biopython workflows for sequence manipulation, file parsing (FASTA/GenBank/PDB), phylogenetics, and programmatic NCBI/PubMed access (Bio.Entrez)… |
| `bioservices` | Provides a Python interface to bioinformatics services including UniProt, KEGG, ChEMBL, Reactome, QuickGO, and UniChem. Used for cross-database protein… |
| `brand-guidelines-generator` | "Create and maintain brand style guides for consistent visual identity" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `browser-testing-with-devtools` | Tests in real browsers via Chrome DevTools MCP. Use when building or debugging anything that runs in a browser. Use when you need to inspect the DOM, capture… |
| `build-iterated-agentic-loop` | build a repo-local skill and install a matching iterated coding-agent GitHub Actions workflow, prompt, memory file, and reference templates |
| `bulk-rnaseq` | Prepares bulk RNA-seq FASTQ, Salmon, STAR or featureCounts output for gene-level differential expression. Covers nf-core/rnaseq and standalone quantification… |
| `cantera` | Runs Cantera homogeneous chemical reactors and evaluates ignition delay with mechanism provenance, conservation checks, and numerical refinement. Use for… |
| `careful` | Safety guardrails for destructive commands (not for general coding cautions). Warns before rm -rf, DROP TABLE, force-pu… |
| `cellprofiler` | Runs reproducible CellProfiler microscopy pipelines for nuclear segmentation, cell counts, and per-object fluorescence measurements. Supports image/channel… |
| `cellxgene-census` | Queries the CZ CELLxGENE Census programmatically for versioned public single-cell and spatial transcriptomics data. Use when you need population-scale cell… |
| `changelog-generator` | "Generate release notes from git commits, updates, or feature lists" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `check` | "Reviews diffs, PRs, release readiness, and publishing follow-through. Use when asked to review, triage issues or PRs, or ship. Not for debugging root causes… |
| `choreograph` | Coordinate several elements that animate together — decide what moves, in what order, how much they overlap, and what stays still — so a group reads as one… |
| `ci-cd-and-automation` | Automates CI/CD pipeline setup. Use when setting up or modifying build and deployment pipelines. Use when you need to automate quality gates, configure test… |
| `ci-fix` | Diagnose and fix GitHub Actions CI failures. Inspects workflow runs and logs, identifies root causes, implements minimal fixes, and pushes to a fix branch. Use… |
| `cli-anything` | Use when the user wants Codex to build, refine, test, validate, or list CLI-Anything harnesses for GUI applications or source repositories. Adapts the full… |
| `cli-anything-adguardhome` | >- Command-line interface for AdGuard Home - Network-wide ad blocking and DNS management via AdGuard Home REST API. Designed for AI agents and power users who… |
| `cli-anything-anygen` | >- Command-line interface for Anygen - A stateful command-line interface for AnyGen OpenAPI — generate professional slides, documents, webs... |
| `cli-anything-cloudanalyzer` | "Command-line interface for CloudAnalyzer — Agent-friendly harness for CloudAnalyzer, a QA platform for mapping, localization, and perception outputs. Supports… |
| `cli-anything-cloudcompare` | "Command-line interface for CloudCompare — Agent-friendly harness for CloudCompare, the open-source 3D point cloud and mesh processing software. Supports 41… |
| `cli-anything-firefly-iii` | "Firefly III CLI - Personal finance management via CLI-Anything" version: "2.0.0" author: "CLI-Anything Community" |
| `cli-anything-freecad` | "Complete CLI harness for FreeCAD parametric 3D CAD modeler (258 commands). Covers ALL workbenches: Part (29 primitives + boolean + mirror + loft + sweep)… |
| `cli-anything-hermes` | Use when the user wants Hermes Agent to build, refine, test, or validate a CLI-Anything harness for a GUI application or source repository. Adapts the… |
| `cli-anything-iterm2` | "Provides the cli-anything-iterm2 commands — the only way to actually send text to iTerm2 sessions, read live terminal output and scrollback history, manage… |
| `cli-anything-iterm2-ctl` | "Provides the cli-anything-iterm2 commands — the only way to actually send text to iTerm2 sessions, read live terminal output and scrollback history, manage… |
| `cli-anything-jumpserver` | Stateful CLI harness for JumpServer bastion host management. Supports asset, user, permission, account, session, audit, and operations management via REST API… |
| `cli-anything-kdenlive` | >- Command-line interface for Kdenlive - A stateful command-line interface for video editing, following the same patterns as the Blender CLI ... |
| `cli-anything-krita` | "CLI harness for Krita digital painting — manage projects, layers, filters, and export via command line. Use when automating Krita workflows, batch processing… |
| `cli-anything-lldb` | Stateful LLDB debugging via LLDB Python API version: 1.0.0 command: cli-anything-lldb install: pip install cli-anything-lldb requires: - lldb (Python bindings)… |
| `cli-anything-mailchimp` | CLI harness for the Mailchimp Marketing API v3.0 — 303 commands across 30 resource groups (lists, campaigns, reports, automations, ecommerce, templates, and… |
| `cli-anything-minimax` | >- Command-line interface for MiniMax AI — chat (MiniMax-M3, MiniMax-M2.7) and speech-2.x TTS via the MiniMax API. |
| `cli-anything-novita` | >- Command-line interface for Novita AI - An OpenAI-compatible AI API client for DeepSeek, GLM, and other models. |
| `cli-anything-nslogger` | CLI harness for NSLogger — parse, filter, export, and monitor NSLogger log files (.rawnsloggerdata / .nsloggerdata) version: 0.1.0 install: pip install… |
| `cli-anything-obsidian` | >- Command-line interface for Obsidian — Knowledge management and note-taking via Obsidian Local REST API. Designed for AI agents and power users who need to… |
| `cli-anything-openscreen` | >- Command-line interface for Openscreen — a screen recording editor. A stateful CLI for editing screen recordings with zoom, speed ramps, trim, crop… |
| `cli-anything-pm2` | >- Command-line interface for PM2 - A stateless CLI for Node.js process management via the PM2 CLI. List, start, stop, restart processes, view logs, and manage… |
| `cli-anything-qgis` | Stateful QGIS CLI for projects, writable layers, features, layouts, exports, and qgis_process operations using the real QGIS runtime. |
| `cli-anything-quietshrink` | Compress macOS screen recordings with zero CPU stress using Apple Silicon's hardware HEVC encoder. Typically reduces file size 70-90% while staying visually… |
| `cli-anything-rekordbox` | >- Command-line interface for Pioneer Rekordbox 6/7 - DJ library and live-deck control via guarded SQLCipher master.db access (pyrekordbox) + virtual MIDI… |
| `cli-anything-rms` | >- Teltonika RMS device management and monitoring CLI |
| `cli-anything-sbox` | >- Agent-native CLI for the s&box game engine (Facepunch Studios, Source 2): project management, scene/prefab editing, material/sound/localization configs, C#… |
| `cli-anything-seaclip` | >- Command-line interface for SeaClip-Lite - A stateless CLI for managing issues, pipelines, agents, schedules, and activity on the SeaClip-Lite project… |
| `cli-anything-slay-the-spire-ii` | >- Command-line interface for Slay the Spire 2 - Control the real game through a local bridge mod HTTP API. Reads normalized game state and sends action… |
| `cli-anything-threemf` | "3MF mesh geometry editor — detect and resize cylindrical holes, repair meshes, compare 3D printing files. Works with BambuStudio and PrusaSlicer 3MF files." |
| `cli-anything-tigris` | >- Command-line interface for Tigris object storage — wraps the official `tigris` CLI to expose buckets, objects, presigned URLs, snapshots, IAM, and scoped… |
| `cli-anything-unimol-tools` | >- Interactive CLI for Uni-Mol molecular property prediction training and inference workflows. |
| `cli-anything-videocaptioner` | >- AI-powered video captioning — transcribe speech, optimize/translate subtitles, and burn them into video via the stable VideoCaptioner backend. Free ASR and… |
| `cli-anything-web-yu-pri` | Use Japan Post Web Yu-pri from a CLI by driving the real browser UI for login, inspection, screenshots, dry-run planning, and contents-form filling. |
| `cli-anything-wiremock` | Python CLI harness for WireMock HTTP mock server administration version: 0.1.0 entrypoint: cli-anything-wiremock |
| `cli-hub-meta-skill` | >- Discover agent-native CLIs for professional software. Access the live catalog to find tools for creative workflows, productivity, AI, and more. |
| `clinical-decision-support` | Prepares and validates research-only clinical decision-support evaluation, evidence-profile, cohort, survival, biomarker/model, privacy, and governance… |
| `clinical-reports` | Creates safety-bounded draft structures and runs local deterministic checks for clinical case, diagnostic, trial, safety, and aggregate research reports. Use… |
| `cloud` | > Documentation reference for using Browser Use Cloud — the hosted API and SDK for browser automation. Use this skill whenever the user needs help with the… |
| `code-review` | "Review the changes since a fixed point (commit, branch, tag, or merge-base) along two axes: Standards (does the code follow this repo's documented coding… |
| `code-review-and-quality` | Conducts multi-axis code review. Use before merging any change. Use when reviewing code written by yourself, another agent, or a human. Use when you need to… |
| `code-simplification` | Simplifies code for clarity. Use when refactoring code for clarity without changing behavior. Use when code works but is harder to read, maintain, or extend… |
| `codebase-design` | Shared vocabulary for designing deep modules. Use when the user wants to design or improve a module's interface, find deepening opportunities, decide where a… |
| `competitive-analysis` | "Analyze competitors systematically. Compare products, features, pricing, positioning, and market strategies. Generate comprehensive competitive intelligence… |
| `contract-review` | "Analyze contracts for risks, check completeness, and provide actionable recommendations. Supports employment contracts, NDAs, service agreements, and more."… |
| `cookie-debugging` | Uses Chrome DevTools MCP for inspecting, debugging, and testing cookies, session state, authentication issues, and cookie consent compliance. Use when… |
| `create-pull-request` | Create a GitHub pull request following project conventions. Use when the user asks to create a PR, submit changes for review, or open a pull request. Handles… |
| `cv-builder` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: hr tags: - cv - resume - builder - generator department: HR/Personal #… |
| `database-lookup` | Queries documented public database APIs with explicit endpoints, filters, pagination, and provenance. Used when a scientific, regulatory, financial, or other… |
| `datamol` | Pythonic wrapper around RDKit with simplified interface and sensible defaults. Preferred for standard drug discovery including SMILES parsing, standardization… |
| `dcf-valuation` | "Build Discounted Cash Flow (DCF) valuation models. Calculate intrinsic value with customizable assumptions. Generate professional valuation reports." version… |
| `debug-optimize-lcp` | Guides debugging and optimizing Largest Contentful Paint (LCP) using Chrome DevTools MCP tools. Use this skill whenever the user asks about LCP performance… |
| `debugging-and-error-recovery` | Guides systematic root-cause debugging. Use when tests fail, builds break, something that worked yesterday broke, behavior doesn't match expectations, or you… |
| `deepchem` | Builds molecular property prediction and MoleculeNet workflows with DeepChem, including SMILES featurization, scaffold or grouped holdouts, masked labels… |
| `deepspot-m` | Generates transcriptome-wide virtual spatial transcriptomics from H&E histology with DeepSpot-M. Used for predicted log1p-CPM expression from 224x224 tiles at… |
| `deeptools` | NGS analysis toolkit. BAM to bigWig conversion, QC (correlation, PCA, fingerprints), heatmaps/profiles (TSS, peaks), for ChIP-seq, RNA-seq, ATAC-seq… |
| `deprecation-and-migration` | Manages deprecation and migration. Use when removing old systems, APIs, or features. Use when migrating users from one implementation to another. Use when… |
| `design-control-loop` | interview the user to design an agentic control loop (sensor, controller, actuator under disturbances) tailored to their codebase, then build it as… |
| `dev-slides` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: presentation tags: - developer - slides - slidev - vue department: Dev… |
| `diagnosing-bugs` | Diagnosis loop for hard bugs and performance regressions. Use when the user says "diagnose"/"debug this", or reports something broken/throwing/failing/slow. |
| `dnanexus-integration` | Builds and operates reproducible genomics workloads on DNAnexus with the dx CLI, dxpy, apps/applets, native workflows, dxCompiler, and Nextflow. Supports… |
| `doc-pipeline` | "Chain document operations into reusable pipelines" version: "1.0" author: claude-office-skills license: MIT # Categorization category: workflow tags: -… |
| `dokobot` | >- Read and extract content from any web page using a real Chrome browser — including SPAs, JavaScript-rendered sites, and complex dynamic pages. Use when… |
| `domain-modeling` | Build and sharpen a project's domain model. Use when discussing codebase terminology, writing or editing a GLOSSARY.md, or recording or editing an ADR. |
| `doubt-driven-development` | Subjects every non-trivial decision to a fresh-context adversarial review before it stands. Use when you want every assumption cross-examined before… |
| `email-classifier` | "Automatically categorize emails by type, priority, and required action" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `email-drafter` | ">" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization category: productivity tags: - email - writing - communication… |
| `esm` | Uses the Biohub esm Python SDK for ESM3 protein generation, ESMC embeddings, and ESMFold2 all-atom folding. Applies to local model inference and Biohub hosted… |
| `etetoolkit` | Analyzes, manipulates, compares, annotates, and visualizes phylogenetic or other hierarchical trees with ETE 4. Supports Newick/Nexus tree I/O, topology edits… |
| `expense-report` | ">" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization category: finance tags: - expense - report - reimbursement… |
| `expense-tracker` | Automate expense tracking, receipt processing, approval workflows, and reimbursement management version: 1.0.0 author: Claude Office Skills category: finance… |
| `facebook-meta-ads` | Automate Facebook and Instagram advertising campaigns, audience targeting, and performance optimization version: 1.0.0 author: Claude Office Skills category… |
| `file-organizer` | "Organize and rename files based on content analysis" version: "1.0" author: claude-office-skills license: MIT # Categorization category: productivity tags: -… |
| `find-animation-opportunities` | Search a codebase or UI for places that don't animate but should, and reject everything that shouldn't. Read-only; it proposes motion with exact values, it… |
| `folklore-variant-evidence` | "Retrieves ClinGen gene-disease validity assertions for a public gene or disease, and reviews source-linked public evidence and literature for one supported… |
| `form-builder` | "Build interactive document forms and questionnaires using docassemble" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `freeze` | Restrict file edits to a specific directory for the session. Blocks Edit, Write and NotebookEdit outside the allowed pa… |
| `frontend-ui-engineering` | Builds production-quality, accessible, responsive user-facing UIs. Use when building or modifying interfaces and pages, creating components, implementing… |
| `genomic-coordinates` | Converts genomic intervals between coordinate conventions, normalises and compares variant representations, and detects assembly or contig-naming mismatches… |
| `genomic-intelligence` | "Predicts regulatory features, gene structure, and expression directly from DNA sequence using Genomic Intelligence's hosted transformer DNA language models —… |
| `gestures` | Build drag, swipe, and sheet interactions that track the finger 1:1 and stay interruptible. Use when building or fixing anything the user drags, swipes… |
| `ginkgo-cloud-lab` | Guides protocol selection, input preparation, pricing checks, and browser ordering on Ginkgo Bioworks Cloud Lab (cloud.ginkgo.bio). Applies to cell-free, E… |
| `git-guardrails-claude-code` | Set up Claude Code hooks to block dangerous git commands (push, reset --hard, clean, branch -D, etc.) before they execute. Use when user wants to prevent… |
| `git-workflow-and-versioning` | Structures git workflow practices. Use when making any code change. Use when committing, branching, resolving conflicts, splitting uncommitted work in a messy… |
| `github-bug-report-triage` | Triage GitHub bug reports for actionability. Use when evaluating whether a bug issue has sufficient detail and identifying missing information from the… |
| `github-issue-dedupe` | Detect duplicate GitHub issues using semantic search and keyword matching. Use when asked to find duplicates, check for similar issues, or set up automated… |
| `glycoengineering` | Analyzes and engineers protein glycosylation by scanning canonical N-glycosylation sequons, describing S/T-rich regions, checking curated glycan evidence, and… |
| `google-ads-manager` | "Google Ads campaign management - campaign setup, keyword research, bid optimization, and performance reporting" version: "1.0.0" author: claude-office-skills… |
| `gstack` | \| Picks the right gstack skill: planning, review, QA, shipping, docs, security or design. Routes QA by intent and browser interaction to /browse. Use when you… |
| `gstack-ship` | Ship it: merge the base, run tests, review the diff, bump VERSION and CHANGELOG, push and create a PR. Use when asked t… |
| `gstack-upgrade` | \| Upgrade gstack to the latest version. Detects global vs vendored install, runs the upgrade, and shows what's new. Use when asked to "upgrade gstack", "update… |
| `gtars` | Supports Gtars for local genomic interval models and set algebra, overlaps and counts, consensus and coverage, tokenization, fragment processing, and… |
| `histolab` | Extracts and preprocesses whole-slide histology image tiles with Histolab. Use for WSI inspection, tissue masks, random/grid/score-based tile extraction, H&E… |
| `html-slides` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: presentation tags: - html - slides - revealjs - web department: All #… |
| `html-to-ppt` | "Convert HTML/Markdown to PowerPoint presentations using Marp" version: "1.0" author: claude-office-skills license: MIT # Categorization category: conversion… |
| `hugging-science` | Discovers and evaluates scientific datasets, models, methodology posts, and Spaces through the Hugging Science catalog. Used when selecting scientific ML… |
| `hunt` | "Finds root cause before any fix. Use when something errors, crashes, regresses, or used to work. Not for code review or new features." when_to_use: "排查, 报错… |
| `hypothesis-generation` | Formulates evidence-bounded scientific questions, candidate hypotheses, rival explanations, causal or associational claims, discriminating predictions… |
| `idea-refine` | Refines raw ideas into sharp, actionable concepts through structured divergent and convergent thinking. Use when an idea is still vague, when you need to… |
| `image-generation` | "Create effective AI image generation prompts for DALL-E, Midjourney, and Stable Diffusion. Generate prompts for various styles and use cases." version… |
| `improve-animations` | Survey a codebase's animation and motion code as a senior motion advisor, then produce a prioritized audit and self-contained implementation plans for other… |
| `improve-claude-md` | improve a CLAUDE.md file using <important if> blocks to improve instruction adherence |
| `improve-codebase-architecture` | Scan a codebase for deepening opportunities, present them as a visual HTML report, then grill through whichever one you pick. disable-model-invocation: true |
| `inspect-in-devtools` | Use this skill to connect to the Chrome DevTools UI for interactive debugging, UI/UX review, Q&A, showing elements/network requests/panels to the user… |
| `investment-memo` | "Write professional investment memorandums for VC, PE, or public market investments. Structure thesis, risks, and recommendations clearly." version: "1.0.0"… |
| `invoice-generator` | "Create professional invoices with proper formatting for freelancers and small businesses. Supports multiple currencies and tax calculations." version: "1.0.0"… |
| `invoice-template` | "Generate professional PDF invoices from templates" version: "1.0" author: claude-office-skills license: MIT # Categorization category: finance tags: - invoice… |
| `iso-standards-readiness` | Prepares and structurally reviews readiness evidence for ISO management-system and laboratory-competence standards - ISO 13485 medical device QMS, ISO 14971… |
| `jira-automation` | Automate Jira project management workflows, sprint planning, issue tracking, and reporting version: 1.0.0 author: Claude Office Skills category… |
| `lab-hardware-cad` | Designs custom laboratory hardware as parametric build123d models and exports fabrication artifacts as STEP, STL, and DXF files - microfluidic chips and molds… |
| `labarchive-integration` | Integrates with the official LabArchives ELN REST-like API and Inventory API v1. Supports regional endpoint selection, signed-request construction, user… |
| `lamindb` | Manages biological datasets and models with LaminDB, including artifact registration, lineage tracking, schema validation, Bionty ontology annotation… |
| `latchbio-integration` | Builds, registers, debugs, and operates bioinformatics workflows on Latch using the Python SDK, CLI, Latch Data and Registry, Nextflow, Snakemake, programmatic… |
| `lead-routing` | "Intelligent lead assignment and routing - AI-powered scoring, territory mapping, round-robin distribution, and workload balancing" version: "1.0.0" author… |
| `learn-taste` | Turn a session's design corrections into rules, with their why, in DESIGN.md, a project skill, or a lint check. disable-model-invocation: true |
| `literature-review` | Conducts systematic, scoping, and narrative literature reviews using PubMed, arXiv, bioRxiv, Semantic Scholar, and other appropriate sources. Use for research… |
| `mageck` | Analyzes pooled CRISPR screen FASTQ reads and guide-count matrices with MAGeCK, validates guide libraries and contrasts, measures replicate and library QC, and… |
| `matlab` | Builds, reviews, migrates, and plans MATLAB or GNU Octave numerical workflows. Use for arrays, tabular/time data, tests, projects, graphics, MAT files, and… |
| `md-slides` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: presentation tags: - markdown - slides - marp department: All # AI… |
| `medchem` | Applies medicinal chemistry filters for compound triage, using drug-likeness rules (Lipinski, Veber, CNS), structural alert catalogs (PAINS, NIBR, ChEMBL)… |
| `meeting-notes` | ">" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization category: productivity tags: - meeting - notes - summary -… |
| `memory-leak-debugging` | Diagnoses and resolves memory leaks in JavaScript/Node.js applications. Use when a user reports high memory usage, OOM errors, or wants to capture, compare, or… |
| `migrate-to-shoehorn` | Migrate test files from `as` type assertions to @total-typescript/shoehorn. Use when user mentions shoehorn, wants to replace `as` in tests, or needs partial… |
| `modal` | Modal is a serverless cloud platform for running Python on demand, including on-demand GPUs. Use when deploying or serving AI/ML models, running… |
| `molfeat` | Featurizes small molecules with Molfeat for QSAR/QSPR, chemical similarity, virtual screening, and molecular ML. Covers ECFP/MACCS fingerprints, RDKit… |
| `narrow-react-prop-types` | narrow React component prop types to match live code paths |
| `nature-experiment-log` | "标准化实验日志记录——直接上传或读取本地图片、语音和文字，产出带 YAML frontmatter 的 Markdown；可选集成飞书 CLI 与 Obsidian。" license: MIT metadata: author: Jiahao8595 hermes: tags: [research… |
| `nature-figure` | >- Create, revise, audit, and export manuscript scientific figures in Python or R. Use for 论文配图、科研绘图、多面板图 and submission-ready plots, or explicitly requested… |
| `nature-literature-pipeline` | \| Complete automated literature discovery pipeline: multi-source search → six-dimension scoring → fine reading → formatted delivery → archival. Combines a… |
| `nature-polishing` | Polish, translate, or tighten existing academic prose while preserving facts, terminology, and evidence boundaries. Use for 论文润色、学术翻译、正文精简, or manuscript LaTeX… |
| `nature-response` | >- Draft, audit, or revise responses to peer review, revision cover letters, and marked-manuscript or LaTeX revision packages. Use for 审稿意见回复、逐点回复、返修信、… |
| `nature-reviewer` | "Provide evidence-grounded mock peer review of scientific manuscripts or excerpts, covering significance, validity, and major/minor concerns. Use for… |
| `nature-writing` | Draft or restructure scientific manuscript arguments, sections, and initial-submission materials from author-provided evidence. Use for… |
| `ncats-arax` | Queries the NCATS Translator ARAX production API for bounded, typed, provenance-rich one-hop and endpoint-pinned two-hop biomedical knowledge-graph… |
| `neurokit2` | Builds and audits reproducible NeuroKit2 research workflows for physiological time-series preprocessing, event/interval analysis, multimodal alignment… |
| `news-monitor` | "Set up news monitoring strategies, analyze news coverage, and synthesize current events. Create news digests and media analysis reports." version: "1.0.0"… |
| `nextflow` | Builds, runs, and debugs Nextflow DSL2 pipelines and nf-core workflows. Use for Nextflow, nf-core, .nf files, nextflow.config, processes/channels/operators… |
| `observability-and-instrumentation` | Instruments code so production behavior is visible and diagnosable. Use when adding logging, metrics, tracing, or alerting. Use when shipping any feature that… |
| `office-hours` | \| YC Office Hours: Startup mode (product/demand validation) and Builder mode (side-project/OSS ideation to design doc); not for narrow code/schema Q&A. Startup… |
| `oil-ui` | "UI design skill for Claude Code, Cursor, Codex & AI coding agents: design, refine, and review frontend interfaces for websites, apps, dashboards, and… |
| `oil-ux` | 新做网页、后台或手机应用而操作流程还没定时使用，先定流程再交给界面实现；简化流程、排查误操作与中断时也使用。理清用户要办成什么、最少做哪些决定、出错或中断后怎样接着办，交付流程方案或有依据的问题清单。界面实现交给 Oil UI（开源版 oil-ui 或 oil-ui-pro），转场手感交给… |
| `ontology-term-resolution` | Resolves free-text scientific labels to ontology term IDs and validates existing CURIEs against the EBI Ontology Lookup Service (OLS4). Also looks up prefixes… |
| `open-source` | > Reference for writing Python code against the browser-use 1.0 open-source library (Agent, Browser, Tools, models, sensitive data, results). Use it whenever… |
| `opencli-adapter-author` | Build or improve an OpenCLI JS adapter using observed site behavior, existing adapters and browser API evidence. For ad-hoc browser interaction, see… |
| `opencli-autofix` | Automatically fix broken OpenCLI adapters when commands fail. Load this skill when an opencli command fails — it guides you through collecting a trace… |
| `opencli-browser` | Drive Chrome with OpenCLI to inspect pages, interact with logged-in sites, capture API evidence, and manage native tabs, groups and windows. For reusable… |
| `openspec-propose` | Propose a new OpenSpec change with all artifacts generated in one step. Use when the user wants to quickly describe what they want to build and get a complete… |
| `opentrons-integration` | Authors, reviews, migrates, simulates, and troubleshoots official Opentrons Python Protocol API v2 protocols for Flex and OT-2 robots. Use for robot-specific… |
| `optimize-for-gpu` | GPU-accelerates scientific Python on NVIDIA hardware and verifies that the result is correct and faster. Use for CUDA/GPU optimization; CPU-bound NumPy, SciPy… |
| `pacsomatic` | Prepares and launches nf-core/pacsomatic matched tumor-normal PacBio HiFi genomics workflows from unaligned BAM inputs. Supports samplesheet generation, pinned… |
| `paper-lookup` | Searches 18 scholarly APIs for papers, preprints, citations, open-access full text, repository records, and journal OA status, and returns results with… |
| `pathml` | "Supports local computational pathology research with PathML: slide loading and tiling, preprocessing and QC, h5path storage, multiplex quantification, spatial… |
| `pathogen-variant-surveillance` | Queries public GenSpectrum LAPIS data for pathogen genomic surveillance, current lineage nomenclature, weekly sequence proportions, reporting delays, and… |
| `peer-review` | Prepares evidence-bounded, constructive peer-review drafts and structured manuscript assessments. Supports authorized review of scientific manuscripts… |
| `pennylane` | Builds and differentiates PennyLane quantum circuits, hybrid PyTorch or JAX models, molecular VQE and QAOA workflows. Use for variational quantum algorithms… |
| `performance-optimization` | Optimizes application performance across frontend, backend, queries, and databases. Use when performance requirements exist, when you suspect performance… |
| `phylogenetics` | Builds and analyzes phylogenetic trees using MAFFT multiple sequence alignment, IQ-TREE maximum likelihood with ModelFinder and branch support, and FastTree… |
| `pi-agent` | Builds with and operates Pi, the minimal terminal coding harness. Use for installing Pi, configuring providers/models/settings/environment variables, creating… |
| `pick-ui-library` | Pick the library for a frontend task from a curated list — primitives, toasts, drawers, command menus, OTP, numbers, charts, virtualization, drag and drop… |
| `plan-ceo-review` | CEO/founder-mode plan review. Rethink the problem, find the 10-star product, challenge premises, expand scope when it c… |
| `plan-eng-review` | Use when planning a feature or reviewing a plan: locks in architecture, data flow, edge cases, tests. Covers performanc… |
| `ppt-visual` | "Design presentation visuals and slide layouts. Create visual concepts, suggest graphics, and provide design specifications for impactful PowerPoint slides."… |
| `pptx-manipulation` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: presentation tags: - pptx - powerpoint - manipulation - editing… |
| `pptx-posters` | Creates and audits editable scientific posters in macro-free PowerPoint (.pptx) from author-approved local content and assets. Used when the requested… |
| `pr` | "Use when writing a PR body." metadata: credits: skill: show-me author: Dex Horthy organisation: Humanlayer url… |
| `prd-writer` | Use when the user asks for a PRD / 需求文档 / 需求分析 / 产品需求文档 / 产品方案 / 功能规格 / 需求评审 / 用户故事 / 版本规划 / 产品设计, or hands over a rough business request that must become an… |
| `primekg` | Queries a pinned Precision Medicine Knowledge Graph (PrimeKG) CSV for typed gene, drug, disease, and phenotype nodes, direct associations, disease context, and… |
| `primer-design` | Designs and audits PCR and RT-qPCR primers with Primer3, explicit thermodynamic conditions, reference-based off-target amplification searches, and traceable… |
| `problem-report` | Diagnose a problem with evidence and then interrogate it in rounds — a code-anchored report (前情 / 代码 / 取证 / 结论 / 未确定 / 提问) followed by numbered questions, each… |
| `proposal-writer` | "Create compelling business proposals that win deals and partnerships" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization… |
| `protocolsio-integration` | Reads, validates, and safely exports protocols.io data with current official REST/MCP contracts, or creates non-executing mutation plans. The bundled client… |
| `prototype` | Build multiple genuinely different versions of a UI piece you describe, rendered behind a visual picker so you can flip through them live and promote the one… |
| `pufferlib` | Version-aware guidance for PufferLib reinforcement-learning environments, vectorization, policies, PuffeRL training, evaluation, and safe checkpoint review… |
| `pybamm` | Simulates lithium-ion battery charge, discharge and rest experiments with PyBaMM, records parameter-set provenance, checks mesh and solver sensitivity, and… |
| `pycalphad` | Computes finite-temperature CALPHAD equilibria, phase fractions, and phase compositions from thermodynamic TDB databases using pycalphad. Use for alloy phase… |
| `pydeseq2` | Performs bulk RNA-seq differential expression analysis with PyDESeq2, including count validation, formula designs, explicit contrasts, Wald tests, FDR… |
| `pyhealth` | Builds and validates PyHealth clinical machine-learning pipelines for EHR, signals, imaging, and medical codes. Use for PyHealth dataset loading, MIMIC-III/IV… |
| `pymc` | Builds and checks Bayesian models with PyMC, including hierarchical models, NUTS MCMC, variational inference, mutable-data predictions, posterior predictive… |
| `pymoo` | Solves and validates single-, multi-, and many-objective optimization with pymoo, including NSGA-II, NSGA-III, MOEA/D, constraints, Pareto approximations… |
| `pyopenms` | Processes mass spectrometry data with pyOpenMS. Supports proteomics and metabolomics workflows—feature detection, peptide/protein identification, label-free… |
| `pysam` | Provides Python/HTSlib workflows for genomic files. Used when reading, querying, filtering, or writing SAM/BAM/CRAM, VCF/BCF, FASTA/FASTQ, or tabix data with… |
| `pytdc` | Provides Therapeutics Data Commons workflows through PyTDC for registry discovery, dataset access, task-aware splits, evaluator metrics, benchmark groups, and… |
| `pytorch-lightning` | Deep learning framework (PyTorch Lightning / lightning package). Organize PyTorch code into LightningModules, configure Trainers for multi-GPU/TPU, implement… |
| `pyzotero` | >- Manages Zotero reference libraries using the pyzotero Python client: retrieves, creates, updates, and deletes items, collections, tags, and attachments via… |
| `qa` | QA-test a website or web app and return a 1-5 quality score (5 = flawless, 1 = broken) with evidence. Use when the user wants to test, QA, evaluate, score, or… |
| `qiime2-amplicon` | Processes paired-end 16S amplicon reads into QIIME 2 ASVs and taxonomy with retained artifact provenance. Checks paired FASTQ manifests, primer orientation… |
| `qiskit` | Builds, simulates, transpiles, and executes quantum circuits with Qiskit and IBM Quantum Runtime. Use for Qiskit 2.x circuits and operators, V2 Sampler or… |
| `rdkit` | Cheminformatics toolkit for fine-grained molecular control. SMILES/SDF parsing, descriptors (MW, LogP, TPSA), fingerprints, substructure search, 2D/3D… |
| `rea-analysis-optimization` | Optimize REA providers and shared analysis workflows for agent context, latency, CPU, and memory while preserving correctness and Evidence. Use for analysis… |
| `rea-changelog-update` | Prepare or rewrite REA release changelogs and GitHub release notes from pinned Git history, with verified contributor thanks and Release Please synchronization. |
| `rea-ci-tests-audit` | Audit REA CI and test suites for correctness, fixture drift, false passes, and measured performance; use for suite or workflow investigations and efficiency… |
| `rea-tool-design` | Audit, investigate, design, or change REA investigation tools, CLI/MCP contracts, provider capabilities, and Evidence semantics. |
| `release-openspec` | >- Use this skill when releasing OpenSpec: audit merged work and changeset coverage, decide whether a catch-up changeset PR is needed, prepare or resume the… |
| `relion` | Validates and executes RELION single-particle cryo-EM refinement and half-map postprocessing. Supports STAR optics/acquisition checks, particle-stack… |
| `research-grants` | Supports research proposal preparation and review for NSF, NIH, DOE, DARPA, and Taiwan NSTC, including opportunity-specific requirements, aims, review… |
| `reverse-engineer-anything` | Reverse engineer native, JVM, managed, Electron/JavaScript, packaged, firmware, and browser targets with REA, and build agent environments (AgentEnv bundles)… |
| `reverse-engineering` | Use when 逆向 macOS 二进制或私有 API：stripped Mach-O、arm64e、Apple 系统进程（Dock/WindowServer/某个 .app），需要 Ghidra headless 静态定位、Hopper（fat/universal、GUI 交互）分析或 LLDB 动态验证，或维护… |
| `review` | Use when you review a diff before it lands: local changes, a branch or a PR. Finds bugs that pass CI and break producti… |
| `review-animations` | Reviews animation and motion code against a high craft bar derived from Emil Kowalski's design engineering philosophy. Default to flagging; approval is earned… |
| `rowan` | Rowan is a cloud-native molecular modeling and medicinal-chemistry workflow platform with a Python API. Use for pKa and macropKa prediction, conformer and… |
| `scaffold-exercises` | Create exercise directory structures with sections, problems, solutions, and explainers that pass linting. Use when user wants to scaffold exercises, create… |
| `scanpy` | Performs Scanpy single-cell RNA-seq QC, normalization, HVG selection, PCA/UMAP/t-SNE, clustering, exploratory marker ranking, pseudobulk preparation… |
| `scholar-evaluation` | Provides qualitative-first, evidence-traceable developmental review of scholarly works and audit low-stakes research-assessment rubrics with optional local… |
| `scientific-brainstorming` | Facilitates evidence-aware scientific ideation with independent generation, structured discussion, explicit assumptions, transparent evaluation, adversarial… |
| `scientific-critical-thinking` | Evaluates scientific claims and evidence quality. Applies to experimental design validity, biases and confounders, statistical interpretation, evidence grading… |
| `scientific-schematics` | Generates scientific diagram drafts using Nano Banana 2 AI with smart iterative refinement. Uses Gemini 3.7 Flash for quality review. Refines when the review… |
| `scientific-slides` | Builds slide decks and presentations for research talks. Used for making PowerPoint slides, conference presentations, seminar talks, research presentations… |
| `scientific-writing` | Drafts, revises, and audits scientific manuscripts or reports with explicit evidence provenance, reporting-guideline coverage, authorship accountability… |
| `scikit-learn` | Supports machine learning in Python with scikit-learn. Applies when working with supervised learning (classification, regression), unsupervised learning… |
| `scikit-survival` | Builds, evaluates, and audits right-censored or competing-risk survival workflows with scikit-survival, including leakage-safe preprocessing, model selection… |
| `scvi-tools` | Fits probabilistic models for single-cell omics, including scVI batch integration, scANVI annotation, totalVI CITE-seq, MultiVI RNA/ATAC integration, and… |
| `security-and-hardening` | Hardens code against vulnerabilities. Use when auditing an input handler for vulnerabilities, when handling user input, authentication, data storage, or… |
| `security-monitoring` | Automate security monitoring, threat detection, incident response, and compliance workflows version: 1.0.0 author: Claude Office Skills category: security… |
| `setup-ts-deep-modules` | Wire dependency-cruiser into a TypeScript repo so each package is a deep module, with implementation hidden in subfolders and reachable only through its… |
| `shap` | Explain and audit machine-learning predictions with SHAP. Use for selecting SHAP explainers and maskers, computing and validating feature attributions… |
| `shipping-and-launch` | Prepares production launches. Use when preparing to deploy to production, or when asking what needs to be in place before shipping. Use when you need a… |
| `show-me` | Help the user understand the current topic visually with concise diagrams, code-shape sketches, and focused HTML artifacts. disable-model-invocation: true |
| `simpy` | Builds, inspects, tests, and analyzes bounded process-based discrete-event simulations with SimPy. Use for event scheduling, resource queues, interrupts… |
| `slack-workflows` | "Slack automation and workflow builder - notifications, standup bots, approval flows, and cross-platform integrations" version: "1.0.0" author… |
| `smart-search` | 基于 opencli 命令的智能搜索路由器。当用户想要使用 OpenCLI、CLI 或 API 搜索、查询、查找或研究信息时，尤其是涉及指定网站、社交媒体、技术资料、新闻、购物、旅游、求职、金融或中文内容时，务必使用此 skill |
| `software-engineering-laws-and-philosophy` | Guides technical decisions, architecture design, planning, and team management using the 56 Laws of Software Engineering. Use when diagnosing organizational… |
| `stable-baselines3` | Trains and evaluates single-agent reinforcement learning with Stable Baselines3 (PPO, SAC, DQN, TD3, DDPG, A2C), Gymnasium custom environments, vectorized… |
| `stripe-payments` | Automate Stripe payment processing, subscription management, invoicing, and financial reporting version: 1.0.0 author: Claude Office Skills category: payments… |
| `subscription-management` | "SaaS subscription lifecycle management - billing, upgrades, downgrades, churn prevention, and revenue optimization" version: "1.0.0" author… |
| `suspicious-email-analyzer` | "Analyze emails for phishing, scam indicators, and security threats" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `sympy` | Performs exact symbolic mathematics with SymPy for algebra, calculus, equation solving, symbolic linear algebra, physics, and lambdify or LaTeX code… |
| `tamarind` | Provides access to a collection of open-source molecular design and structural biology tools on the Tamarind Bio platform, via its REST API or MCP server — no… |
| `taste-brand-mark` | Construct a one-colour logo, wordmark, lockups and favicon for a client whose page has no existing identity. |
| `taste-illustrate` | Draw a product, its output or a game's world for a drawn page (a game, a mascot app, an illustrated brand) when suitable artwork is missing. Never for a… |
| `taste-image-direction` | Compose local photographs into an editorial sequence for a place, project or product. Use it when crop, scale and the relationship between frames can show more… |
| `taste-style-index` | Use with index directions in Taste Skill for a portfolio, catalogue, publication or schedule. |
| `taste-style-objects` | Use with object directions in Taste Skill for a product, material sample or still life. |
| `taste-style-operations` | Use with Taste Skill operations directions for scheduling, reconciliation, allocation, monitoring or review. |
| `taste-style-print` | Use with print directions in Taste Skill for posters, publications and invitations. |
| `taste-style-workspace` | Use with workspace directions in Taste Skill for editors, settings, dashboards and queues. |
| `tdd` | Test-driven development. Use when the user wants to build features or fix bugs test-first, mentions "red-green-refactor", or wants integration tests. |
| `terraform-style-check` | Generate Terraform HCL code following HashiCorp's official style conventions and best practices. Use when writing, reviewing, or generating Terraform… |
| `test-auth-bootstrap` | >- Automatically obtain a valid auth token (or full account) in a dev/test environment so E2E verification can run without asking the human for credentials… |
| `test-driven-development` | Drives development with tests using the red-green-refactor loop. Use when implementing any logic, fixing any bug, or changing any behavior. Use when you need… |
| `timesfm-forecasting` | Performs zero-shot time-series forecasting with Google's TimesFM, including regular-grid CSV preparation, quantile forecasts, XReg covariates, and held-out… |
| `torchdrug` | Builds and troubleshoots TorchDrug 0.2.1 workflows for molecular graphs, property prediction, self-supervised pretraining, molecule generation, retrosynthesis… |
| `transcription-automation` | Automate audio/video transcription, meeting notes, subtitle generation, and content processing version: 1.0.0 author: Claude Office Skills category: multimedia… |
| `ui` | "Produces distinctive production UI and screenshot-grounded visual polish. Use when building or restyling pages, components, or typography. Not for backend… |
| `umap-learn` | Applies UMAP-learn to nonlinear dimensionality reduction, 2D/3D embeddings, clustering preprocessing, supervised or semi-supervised UMAP, DensMAP, AlignedUMAP… |
| `uncertainty-and-units` | Tracks physical units and propagates measurement uncertainty in scientific calculations using pint and uncertainties. Use for unit conversion and dimensional… |
| `unfreeze` | Clear the freeze boundary set by /freeze, allowing edits to all directories again. Use when you want to widen edit scop… |
| `vercel-cli-with-tokens` | Deploy and manage projects on Vercel using token-based authentication. Use when working with Vercel CLI using access tokens rather than interactive login —… |
| `vercel-composition-patterns` | React composition patterns that scale. Use when refactoring components with boolean prop proliferation, building flexible component libraries, or designing… |
| `vercel-react-best-practices` | React and Next.js performance optimization guidelines from Vercel Engineering. This skill should be used when writing, reviewing, or refactoring React/Next.js… |
| `vercel-react-native-skills` | React Native and Expo best practices for building performant mobile apps. Use when building React Native components, optimizing list performance, implementing… |
| `vercel-react-view-transitions` | Guide for implementing smooth, native-feeling animations using React's View Transition API (`<ViewTransition>` component, `addTransitionType`, and CSS view… |
| `visual-pr` | Only use when the user explicitly invokes this skill by name. |
| `waypoint-bio` | Supports work with Outpost Bio's open microbiome foundation models - the Waypoint checkpoints (Waypoint-6m, Waypoint-45m, Waypoint-170m), the Atlas pretraining… |
| `web-accessibility-audit` | Audit web applications for WCAG accessibility compliance. Use when asked to run accessibility checks, identify common violations, and provide remediation… |
| `web-design-guidelines` | Review UI code for Web Interface Guidelines compliance. Use when asked to "review my UI", "check accessibility", "audit design", "review UX", or "check my site… |
| `web-performance-audit` | Audit web performance using Chrome DevTools MCP. Use when asked to audit, profile, debug, or optimize page load performance, Lighthouse scores, or site speed… |
| `webapp-testing` | Test local web applications with Playwright. Use when asked to verify frontend functionality, debug UI behavior, capture browser screenshots, or inspect… |
| `webhook-automation` | Build and manage webhook-based integrations for real-time event processing and API connections version: 1.0.0 author: Claude Office Skills category… |
| `weekly-report` | ">" version: "1.0.0" author: Claude Office Skills Contributors license: MIT # Categorization category: productivity tags: - report - weekly - status - update… |
| `wizard` | Generate an interactive bash wizard that walks a human through steps only they can perform. Use when provisioning infrastructure, setting up credentials or CI… |
| `writing-guidelines` | Review docs/prose for Writing Guidelines compliance. Use when asked to "review my docs", "check writing style", "audit prose", "review docs voice and tone", or… |
| `x402` | Set up Browser Use Cloud payments with x402 — pay per request from a crypto wallet (USDC on Base mainnet), no signup or API key. Two setups it works out up… |
| `xlsx-manipulation` | "Create, edit, and manipulate Excel spreadsheets programmatically using openpyxl" version: "1.0" author: claude-office-skills license: MIT # Categorization… |
| `zarr-python` | Stores and queries chunked N-D scientific arrays with Zarr-Python 3, including codecs, sharding, S3/GCS storage, and NumPy/Dask/Xarray integration. Use for… |

## Content & media（25）

| 技能 | 说明 |
|---|---|
| `ads-copywriter` | "Multi-platform ad copy generation for Google Ads, Meta/Facebook, TikTok, LinkedIn with A/B testing variants" version: "1.0.0" author: claude-office-skills… |
| `cirq` | Google quantum computing framework. Use when targeting Google Quantum AI hardware, designing noise-aware circuits, or running quantum characterization… |
| `cli-anything-comfyui` | >- Command-line interface for ComfyUI - AI image generation workflow management via ComfyUI REST API. Designed for AI agents and power users who need to queue… |
| `cli-anything-drawio` | >- Command-line interface for Drawio - A CLI harness for **Draw.io** — create, edit, and export diagrams from the command line.... |
| `cli-anything-gimp` | >- Command-line interface for Gimp - A stateful command-line interface for image editing, built on Pillow. Designed for AI agents and pow... |
| `cli-anything-mermaid` | >- Command-line interface for Mermaid Live Editor - Create, edit, and render Mermaid diagrams via stateful project files and mermaid.ink renderer URLs… |
| `cli-anything-musescore` | CLI for music notation — transpose, export PDF/audio/MIDI, extract parts, manage instruments requires: MuseScore 4 (musescore.org) entry_point… |
| `cli-anything-shotcut` | >- Command-line interface for Shotcut - A stateful command-line interface for video editing, built on the MLT XML format. Designed for AI ag... |
| `content-research-writer` | "Research topics and write content like blog posts, articles, and copy" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `design-taste-frontend` | >- Design, build or critique distinctive websites, landing pages, product pages, portfolios and working web dashboards. Use for new frontend work, redesigns or… |
| `design-ux-engineer` | Use when the user asks for product or UX design, a high-fidelity runnable prototype, a design system or semantic design tokens, cross-platform interface work… |
| `diagram-creator` | "Create professional diagrams using Mermaid, PlantUML, and other text-based diagram tools. Generate flowcharts, sequence diagrams, architecture diagrams, and… |
| `emil-design-eng` | Emil Kowalski's design-engineering philosophy for UI polish, component design, animation decisions, and the invisible details that make software feel great… |
| `experimental-design` | Designs experiments and studies BEFORE data is collected — choosing a design, randomizing, blocking, and laying out treatment combinations so results are… |
| `generate-image` | Generates or edits images with AI models through the OpenRouter Image API (Gemini, Seedream, Recraft, GPT-Image, Riverflow). Use for photos, illustrations… |
| `impeccable` | "Use when the user wants to design, redesign, shape, critique, audit, polish, simplify, harden, animate, or otherwise improve a frontend interface: websites… |
| `latex-posters` | "Creates research posters in LaTeX using beamerposter, tikzposter, or baposter. Use for conference posters, academic presentations, multi-column scientific… |
| `nature-image2ppt` | "Reconstruct slide images, screenshots, scanned PDFs, or image-only PPTX files as object-level editable PowerPoint. Use for 图片转可编辑PPT、截图还原PPT and diagram… |
| `nature-social-science` | 社会科学及相邻学科学术写作与选题论证工作台，覆盖选题构思、文献梳理、论证组织、学术表达四大要素。Use for 找论文题目/研究问题、把兴趣或宽泛主题变成可讨论的研究方向、文献综述与领域版图、区分"研究少"与真正未决的知识问题、设计证据路线与主张边界、新颖性审计与"审稿人2"式攻击、博士/论文可行性评估、导师沟通话术、… |
| `plan-design-review` | \| Designer's eye plan review (interactive; for live-UI visual fixes, use /design-review). Rates each design dimension 0-10, explains what would make it a 10… |
| `social-publisher` | "Multi-platform social media publishing automation - schedule, post, and track content across TikTok, Instagram, YouTube, LinkedIn, and more" version: "1.0.0"… |
| `taste-mascot` | Draw an original SVG brand character and a small family of poses when a landing page has a recurring role for a host or guide. |
| `taste-style-photographic` | Frame photos or film for Taste Skill on phones and desktops. |
| `write` | "Rewrites and polishes Chinese or English prose, technical instructions, and product copy. Use when drafting, editing, localizing, or cutting AI tone. Not for… |
| `write-swift` | How to write modern Swift well — modeling with value types, Swift 6 data-race safety and approachable concurrency (@concurrent, main-actor-by-default, actors… |

## Data & analysis（74）

| 技能 | 说明 |
|---|---|
| `analysis-artifacts` | Generate reproducible analysis artifacts — SQL queries, Python visualizations, and summary tables — as you work through a BigQuery data analysis. Use when… |
| `analytical-method-validation` | Plans, executes, and documents validation, verification, and transfer of analytical procedures under the governing framework - ICH Q2(R2) and Q14, USP… |
| `anndata` | Handles annotated matrices in single-cell analysis, .h5ad and Zarr files, and integration with the scverse ecosystem. This is the data format skill—for… |
| `archify` | "Use when visualizing requirements, Mermaid or code as architecture, workflow, sequence, data-flow, lifecycle/state, ERD, class, tree, timeline or waterfall… |
| `bids` | > Organizes, queries, validates, and converts Brain Imaging Data Structure (BIDS) datasets. Supports organizing neuroscience and biomedical data (MRI, EEG… |
| `break-ui` | Try to break a piece of UI by feeding it worst-case data — long names, unbreakable emails, one-letter names, missing fields, huge counts, zero items, long… |
| `chart-designer` | "Design effective data visualizations and charts. Generate chart configurations for ECharts, Chart.js, and other libraries. Create dashboards and reports."… |
| `cli-anything-audacity` | >- Command-line interface for Audacity - A stateful command-line interface for audio editing, following the same patterns as the GIMP and Ble... |
| `cli-anything-blender` | >- Command-line interface for Blender - A stateful command-line interface for 3D scene editing, following the same patterns as the GIMP CLI ... |
| `cli-anything-calibre` | >- Command-line interface for Calibre - A stateful CLI harness for e-book library management, metadata editing, and format conversion wrapping the real Calibre… |
| `cli-anything-eth2-quickstart` | >- Use eth2-quickstart to autonomously deploy a hardened Ethereum node, install execution and consensus clients, configure validator metadata, expose RPC… |
| `cli-anything-inkscape` | >- Command-line interface for Inkscape - A stateful command-line interface for vector graphics editing, following the same patterns as the GI... |
| `cli-anything-live2d` | "Inspect, validate, edit, lint, diff, batch-manage, and deploy Live2D Cubism models (.model3.json) from the command line." metadata: { "cli-anything": {… |
| `cli-anything-nsight-graphics` | Windows-first CLI harness for Nsight Graphics capture, GPU Trace summary, and ngfx-replay analysis version: 0.2.0 command: cli-anything-nsight-graphics… |
| `cli-anything-obs-studio` | >- Command-line interface for Obs Studio - A stateful command-line interface for OBS Studio scene collection editing, following the same patter... |
| `cli-anything-openrefine` | "Use OpenRefine through an agent-native CLI for importing messy data, applying JSON operation histories, inspecting rows, exporting cleaned data, and managing… |
| `cli-anything-wavetone` | "Control WaveTone 2.61 workflows through a JSON manifest and launch the real Windows WaveTone executable." |
| `crypto-report` | "Analyze cryptocurrency projects with tokenomics, on-chain metrics, and market analysis. Generate comprehensive crypto research reports." version: "1.0.0"… |
| `data-analysis` | "Analyze spreadsheet data, generate insights, create visualizations, and build reports from Excel/CSV data." version: "1.0.0" author: claude-office-skills… |
| `data-extractor` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: parsing tags: - extraction - data - unstructured department: All # AI… |
| `data-pipeline` | "Data pipeline and ETL automation - extract, transform, load workflows for data integration and analytics" version: "1.0.0" author: claude-office-skills… |
| `database-sync` | Automate database synchronization, replication, migration, and cross-platform data integration version: 1.0.0 author: Claude Office Skills category: data tags… |
| `datalad` | Retrieves, versions, and publishes scientific datasets with DataLad and git-annex, and captures computational provenance with datalad run, rerun, and… |
| `dbt-model-index` | Provide a lookup index of dbt models (BigQuery tables) to guide query writing against a data warehouse. Use when you need to query, analyze, or look up data in… |
| `depmap` | Retrieves and analyzes Cancer Dependency Map (DepMap) release data, including CRISPR Chronos gene effects, cancer model annotations, omics biomarkers, and… |
| `diagram-design` | Create branded architecture, architecture delta, IT current-state, flowchart, sequence, state machine, ER/data model, steps, timeline, git graph, swimlane… |
| `documd-visuals` | > Create text-driven visuals in Markdown: charts, diagrams, cards, architecture and page layouts. Charts and analytical views (bar, line, pie, heatmap… |
| `email-marketing` | "Email marketing automation - campaign creation, sequence building, A/B testing, deliverability optimization, and analytics" version: "1.0.0" author… |
| `etl-pipeline` | Design and automate Extract, Transform, Load data pipelines for data integration and analytics version: 1.0.0 author: Claude Office Skills category: data tags… |
| `exploratory-data-analysis` | "Performs bounded, local exploratory analysis of explicitly supported scientific files. Supports redacted CSV/TSV/JSON profiles; optional NumPy, HDF5… |
| `financial-modeling` | "Build integrated financial models with 3-statement projections. Create income statement, balance sheet, and cash flow models with proper linkages." version… |
| `fix-layout-shift` | Find and fix every layout shift in an app — content that jumps when fonts, images, or data arrive, buttons that move right before you click them, text that… |
| `flowkit` | Analyzes flow cytometry data with FlowKit, including spillover compensation, logicle and biexponential transforms, hierarchical gating, GatingML strategies… |
| `geomaster` | Supports geospatial research workflows for remote sensing, vector and raster GIS, spatial statistics, terrain and network analysis, and machine learning for… |
| `geopandas` | Guidance and local audit tools for Python workflows that directly use GeoPandas GeoSeries, GeoDataFrame, spatial operations, or vector-data I/O. license: MIT… |
| `imaging-data-commons` | Queries and downloads public cancer imaging data from NCI Imaging Data Commons. Supports IDC collection discovery, DICOM access, radiology (CT, MR, PET) and… |
| `infographic` | "Design infographic layouts and content structure. Plan visual storytelling with data, icons, and text hierarchy for impactful information design." version… |
| `infographics` | "Creates and reviews infographics with Nano Banana 2 via OpenRouter. Use for statistical summaries, timelines, comparisons, processes, and visual explanations… |
| `layout-analyzer` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: parsing tags: - layout - analysis - structure - surya department: All #… |
| `mailchimp-automation` | Automate Mailchimp email marketing campaigns, audience management, automations, and analytics version: 1.0.0 author: Claude Office Skills category: marketing… |
| `market-research-reports` | Builds evidence-traceable market research reports and assumption-driven market sizing or forecast scenarios. Use for market definition, industry and customer… |
| `molecular-dynamics` | Runs and analyzes molecular dynamics simulations with OpenMM and MDAnalysis. Sets up protein/small molecule systems, defines force fields, runs energy… |
| `nature-data` | "Draft or audit manuscript Data/Code Availability statements, dataset access routes, repository plans, and FAIR metadata. Use for 数据可用性声明、数据共享、数据仓库选择 and… |
| `nature-statistics` | "Audit or improve manuscript statistical reporting, including experimental units, replication, uncertainty, tests, and figure statistics. Use for… |
| `networkx` | Creates, analyzes, and visualizes complex networks and graphs in Python with NetworkX. Use when working with network/graph data structures, computing graph… |
| `neuropixels-analysis` | Analyzes Neuropixels extracellular recordings end-to-end with SpikeInterface. Covers loading SpikeGLX/Open Ephys/NWB data, preprocessing, drift/motion… |
| `notion-mcp` | Use when interacting with Notion workspace via MCP tools - creating, searching, updating pages, databases, views, comments, or querying data. Requires Notion… |
| `nwb-conversion` | Converts neuroscience acquisition data to Neurodata Without Borders files with NeuroConv and PyNWB, preserves metadata and timebases, checks evidence-based… |
| `openpiv` | Performs Particle Image Velocimetry (PIV) analysis with OpenPIV. Use when extracting velocity fields from PIV image pairs, analyzing fluid dynamics or flow… |
| `pathway-enrichment` | Performs pathway and gene-set enrichment analysis on gene lists or ranked gene data and interprets the results. Used when the user has a set of genes… |
| `pkpd-modeling` | Pharmacokinetic and pharmacodynamic modelling and simulation - non-compartmental analysis, compartmental and population PK, PK/PD and exposure-response, TMDD… |
| `polars` | High-performance DataFrame library for Python ETL, analytics, and pandas migration. It supports expression-based data manipulation with lazy query… |
| `polars-bio` | Performs genomic interval overlap, nearest, merge, coverage, complement and subtraction on Polars DataFrames, and reads or writes BED, VCF, BCF, BAM, CRAM… |
| `pydicom` | Reads, inspects, writes, transforms, and preflights local DICOM datasets and pixel data. Applies to DICOM metadata, transfer syntaxes, compression plugins… |
| `pymatgen` | Analyzes, validates, converts, and transforms materials structures and computed materials data with pymatgen. Use for local phase diagrams, symmetry… |
| `remove-animations` | Find the animations an interface doesn't need and remove them — motion on keyboard actions, high-frequency surfaces, functional data, and decoration with no… |
| `report-generator` | "Generate professional data reports with charts, tables, and visualizations" version: "1.0" author: claude-office-skills license: MIT # Categorization… |
| `saas-metrics` | "SaaS business metrics analysis - MRR, ARR, Churn, LTV, CAC, cohort analysis, and investor reporting" version: "1.0.0" author: claude-office-skills license… |
| `scientific-visualization` | Creates and audits truthful, accessible, publication-ready scientific figures with Matplotlib, Seaborn, or Plotly. Use it for figure design, multi-panel… |
| `scikit-bio` | Biological data toolkit. Sequence analysis, alignments, phylogenetic trees, diversity metrics (alpha/beta, UniFrac), ordination (PCoA), PERMANOVA, FASTA/Newick… |
| `scvelo` | Performs RNA velocity analysis with scVelo from spliced and unspliced single-cell RNA counts. Fits deterministic or dynamical models, examines gene phase… |
| `seaborn` | Creates Seaborn statistical visualizations with pandas integration for distributions, relationships, categorical comparisons, regression displays, pair plots… |
| `sheets-automation` | "Google Sheets automation workflows - data sync, task management, reporting dashboards, and multi-platform integrations" version: "1.0.0" author… |
| `statistical-analysis` | Guided statistical analysis for research data - test selection, assumption checking, effect sizes, power analysis, Bayesian alternatives, and APA-formatted… |
| `statistical-power` | Calculates sample sizes and statistical power for study planning. Applies when someone asks "how many subjects/samples/replicates do I need", wants an a priori… |
| `statsmodels` | Fits and diagnoses Python statistical models including OLS, GLM, discrete and mixed models, ARIMA and SARIMAX. Supports coefficient inference, marginal… |
| `stock-analysis` | "Analyze stocks with fundamental and technical analysis. Supports US, China A-shares, and Hong Kong markets. Generate investment reports with key metrics."… |
| `taste-data-picture` | Make a page claim visible as a time trace, comparison, range, schedule or meter. Use it when the reader needs to see a relationship between quantities or… |
| `taste-style-character` | Use with character directions in Taste Skill for original figures that teach an interaction or react to state. |
| `taste-style-signal` | Use with signal directions in Taste Skill for software marketing, sound and data examples. |
| `tiktok-marketing` | "TikTok content strategy, video creation workflows, posting optimization, and analytics. Based on n8n automation templates." version: "1.0.0" author… |
| `torch-geometric` | Supports PyTorch Geometric (PyG) graph neural networks — node/link/graph classification, message passing (GCN, GAT, GraphSAGE, GIN), heterogeneous graphs… |
| `usfiscaldata` | Queries the U.S. Treasury Fiscal Data REST API for federal financial data. No API key required. Use for national debt (Debt to the Penny), Daily Treasury… |
| `vaex` | Processes large tabular scientific datasets with Vaex expressions, filtered views, streamed statistics, binned visualizations, and file conversion. Use for… |

## Other（13）

| 技能 | 说明 |
|---|---|
| `cli-anything-ccswitch` | "CLI interface for CC Switch — manage AI coding tool configurations from the terminal" |
| `cli-anything-mubu` | >- Command-line interface for Mubu - Canonical packaged entrypoint for the Mubu live bridge.... |
| `cli-anything-zoom` | >- Command-line interface for Zoom - CLI harness for **Zoom** — manage meetings, participants, and recordings from the command line via t... |
| `cli-anything-zotero` | >- CLI harness for Zotero. |
| `draw-ui` | "设计 App、后台、游戏界面和完整网站落地页，生成 UI 设计稿；按需把设计稿或截图还原为 HTML/CSS、现有前端项目或微信小程序。用户要求页面设计、完整落地页、截图还原或小程序高保真时使用。不用于普通插画、海报、故事板、纯图片编辑或无设计任务的业务代码修改。" |
| `incremental-implementation` | Delivers changes incrementally in thin, verifiable slices. Use when implementing any feature or change that touches more than one file, or when picking up the… |
| `nature-ref-verifier` | >- 对学术文献逐条执行多源交叉验证，逐字段对比作者、标题、年份、卷期、页码， 标记卷年/DOI年冲突、作者顺序异常、页码偏差等问题，输出结构化验证报告。 可批量处理整篇论文/开题报告的参考文献列表，也可单条校验，支持与 Zotero 同步修正。 |
| `nature-rockmech` | > NOT for Nature-portfolio targets. This is an overlay for English-language rock-mechanics and mining-engineering journals (IJRMMS, RMRE, TUST, IJMST, JRMGE)… |
| `oil-motion-effect` | 设计、实现和优化网页与 App 的界面动效：按下与开关反馈、状态切换、弹层与页面转场、一镜到底、首屏出场、列表增删、数字变化、滚动与指针编排；以原生 CSS 与定制曲线优先，用 6 条工程避坑配方兜住真实硬伤，再用脚本体检并逐帧截图看手感。用户要求优化网站或 App… |
| `tellurium` | Simulates biochemical kinetic models from SBML or Antimony with Tellurium and libRoadRunner, checks model units, compares deterministic parameter… |
| `tiledbvcf` | Stores and retrieves genomic variant calls with TileDB-VCF. Use for indexed single-sample VCF/BCF ingestion, incremental cohorts, region and sample queries… |
| `to-questionnaire` | Turn a decision you can't fully answer into a questionnaire for someone else to fill in. disable-model-invocation: true |
| `wait-what` | "Stop. That last message did not land: re-pitch it." disable-model-invocation: true |

## Planning & process（48）

| 技能 | 说明 |
|---|---|
| `aeon` | This skill should be used for time series machine learning tasks including classification, regression, clustering, forecasting, anomaly detection… |
| `cli-anything-eez-studio` | "Use EEZ Studio from the command line: inspect and modify native .eez-project files, edit LVGL screens/widgets, manage SCPI commands, and invoke the real EEZ… |
| `cli-anything-godot` | >- Agent-native CLI for Godot project management, scenes, exports, and script execution. |
| `cli-anything-unrealinsights` | "Capture Unreal Engine traces, inspect Trace Store files, keep Unreal Insights GUI open, and export/summarize timing/counter data." |
| `consciousness-council` | Structures a multi-perspective council exercise for decisions, research trade-offs, and creative challenges. Simulates thinking archetypes, separates evidence… |
| `constraint-driven-development` | Establishes a project's quality bar as a written contract and stops agents quietly lowering it. Interviews the user on which dimensions matter, supplies sane… |
| `dhdna-profiler` | Applies the DHDNA framework as an exploratory rubric for reasoning and writing patterns in supplied text. Used for explicit requests for DHDNA, cognitive-style… |
| `draft-openspec-docs` | Collaborative page-drafting mode for the OpenSpec docs. Builds a scratch plan inside the target page (purpose, structure, numbered draft steps), iterates on it… |
| `flowio` | Reads, inspects, and writes Flow Cytometry Standard (FCS) 2.0, 3.0, and 3.1 files with FlowIO. Use for low-level FCS metadata and channel inspection, NumPy… |
| `fluidsim` | Plans, configures, inspects, restarts, and analyzes bounded FluidSim computational-fluid-dynamics simulations with explicit numerical-validity and HPC safety… |
| `geniml` | "Supports audited local Geniml genomic-interval workflows: validate BED and universe contracts, plan Region2Vec or scEmbed runs, inspect model/tokenizer… |
| `get-available-resources` | Detects host inventory and effective CPU, memory, disk, scheduler, container, and accelerator limits when a user asks for resource-aware planning or before a… |
| `grill-me` | A relentless interview to sharpen a plan or design. disable-model-invocation: true |
| `grilling` | Grill the user relentlessly about a plan, decision, or idea. Use when the user wants to stress-test their thinking, or uses any 'grill' trigger phrases. |
| `hypogenic` | Plans and audits use of ChicagoHAI HypoGeniC/HypoRefine for LLM-assisted hypothesis generation from labeled text datasets. Use for the `hypogenic` package, its… |
| `interview-me` | Extracts what the user actually wants instead of what they think they should want. Achieves this through one-question-at-a-time interview until ~95% confidence… |
| `matchms` | Processes, cleans, compares, and searches tandem mass spectra with matchms. Use for MS/MS file I/O, metadata harmonization, peak filtering, spectral… |
| `motion-spec` | Turn vague motion requests ("make it smoother / more premium / add some animation / 丝滑一点 / 高级感 / 动效") into a concrete, reference-grounded spec BEFORE writing… |
| `nature-shared` | Internal shared-reference support package for installed Nature Skills, including nature-writing, nature-polishing, nature-response, nature-reader, and… |
| `nmrglue` | Processes calibrated one-dimensional complex NMR free-induction decays with nmrglue into phased spectra, peak candidates, and signed integration regions. Use… |
| `omero-integration` | Inspects and automates microscopy data workflows against OMERO.server with omero-py, BlitzGateway, OMERO CLI, tables, annotations, ROIs, rendering, and… |
| `onekgpd` | > Queries the 1000 Genomes Project dataset (3,202 whole-genome-sequenced individuals, GRCh38) at the level of individual participants. Use when a question is… |
| `openspec` | The starting point for anything OpenSpec. Use for any edit to openspec/config.yaml, even a single rule. Use when the user asks for OpenSpec work without naming… |
| `openspec-apply-change` | Implement tasks from an OpenSpec change. Use when the user wants to start implementing, continue implementation, or work through tasks. Also use when the user… |
| `openspec-bulk-archive-change` | Archive multiple completed OpenSpec changes at once. Use when archiving several parallel changes. Also use for a plural archive request - "openspec… |
| `openspec-continue-change` | Continue working on an OpenSpec change by creating the next artifact. Use when the user wants to progress their change, create the next artifact, or continue… |
| `openspec-explore` | Enter OpenSpec explore mode - a thinking partner for exploring ideas, investigating problems, and clarifying requirements in a project that uses OpenSpec. Use… |
| `openspec-ff-change` | Fast-forward through OpenSpec artifact creation. Use when the user wants to quickly create all artifacts needed for implementation without stepping through… |
| `openspec-new-change` | Start a new OpenSpec change using the experimental artifact workflow. Use when the user wants to create a new feature, fix, or modification with a structured… |
| `openspec-onboard` | Guided onboarding for OpenSpec - walk through a complete workflow cycle with narration and real codebase work. Also use when the user says "openspec onboard"… |
| `openspec-sync-specs` | Sync delta specs from an OpenSpec change to main specs. Use when the user wants to update main specs with changes from a delta spec, without archiving the… |
| `openspec-update-change` | Update an OpenSpec change by revising its existing planning artifacts and keeping them coherent with one another. Use when the user wants to revise a change's… |
| `openspec-verify-change` | Verify implementation matches OpenSpec change artifacts. Use when the user wants to validate that implementation is complete, correct, and coherent before… |
| `planning-and-task-breakdown` | Breaks work into ordered tasks. Use when you have a spec or clear requirements and need to break work into implementable tasks. Use when a task feels too large… |
| `qutip` | Simulate and audit closed and open quantum-system models with QuTiP 5, including deterministic, trajectory, steady-state, spectral, and phase-space workflows… |
| `retro` | "Conduct a retrospective on a coding session." disable-model-invocation: true |
| `scheduler` | Schedule on-device reminders and local actions only. Use this skill to set personal reminders or run lightweight, local tasks at a specific time or interval… |
| `spec-driven-development` | Creates specs before coding. Use when starting a new project, feature, or significant change and no specification exists yet. Use when drafting a PRD or… |
| `think` | "Turns rough ideas into approved, decision-complete plans before coding. Use when planning architecture, judging whether to build, or writing a handoff. Not… |
| `to-spec` | "Turn the current conversation into a spec and publish it to the project issue tracker: no interview, just synthesis of what you've already discussed."… |
| `vercel-optimize` | "Use for Vercel cost and performance optimization on deployed projects, especially Next.js, SvelteKit, Nuxt, and limited Astro apps. Collect Vercel metrics… |
| `wayfinder` | Plan a huge chunk of work (more than one agent session can hold) as a shared map of decision tickets on your issue tracker, and resolve them one at a time… |
| `what-if-oracle` | Supports structured what-if scenario analysis for research planning, experimental contingencies, and scientific project decisions. Explores favorable… |
| `write-openspec-docs` | Switches into OpenSpec docs-writing mode; loads the house style guide and drafts or revises pages in its voice (action-first, no preamble, scannable). Use when… |
| `write-plan` | Write an evidence-anchored implementation plan in the house style — classify first, measure the facts, keep a decision ledger that separates verified from… |
| `writing-beats` | Writing, exploit; assemble raw material into a journey of beats, grounding each term before a beat leans on it. disable-model-invocation: true |
| `writing-fragments` | "Writing, explore: mine raw fragments, no structure yet." disable-model-invocation: true |
| `writing-shape` | "Writing, exploit: shape raw material into an article, paragraph by paragraph." disable-model-invocation: true |

## Product & business（12）

| 技能 | 说明 |
|---|---|
| `13c-metabolic-flux` | Estimates intracellular metabolic fluxes from steady-state carbon-13 isotope-tracing measurements using validated atom maps, mfapy isotope simulation… |
| `accessibility-engineering` | Audits existing interfaces for WCAG 2.2 AA conformance and remediates the violations found. Use when auditing a page or component for accessibility, running… |
| `cobrapy` | Performs constraint-based metabolic modeling with COBRApy, including FBA, pFBA, FVA, gene knockouts, flux sampling, growth media, production envelopes, gap… |
| `customer-success` | "Customer success management - onboarding, health scoring, QBRs, expansion playbooks, and retention strategies" version: "1.0.0" author: claude-office-skills… |
| `implement` | "Implement a piece of work based on a spec or set of tickets." disable-model-invocation: true |
| `implement-spec` | "Implement the result of /to-spec and /to-tickets in code." disable-model-invocation: true |
| `intercom-automation` | Automate Intercom customer messaging, support workflows, user engagement, and product tours version: 1.0.0 author: Claude Office Skills category: support tags… |
| `nature-citation` | "Find and verify Nature/CNS-family literature supporting manuscript claims, with claim-to-source mapping and reference-manager export. Use for… |
| `pylabrobot` | Develops and reviews PyLabRobot lab-automation resources, liquid-handling plans, offline simulations, and supported-device integrations. Supports PyLabRobot… |
| `relsa-severity-assessment` | Supports multivariate severity assessment and exploratory endpoint-time score forecasting for laboratory animal studies using the RELSA (RELative Severity… |
| `to-tickets` | Break a plan, spec, or the current conversation into a set of tracer-bullet tickets, each declaring its blocking edges, published to the configured tracker… |
| `zendesk-automation` | Automate customer support workflows with Zendesk ticket management, routing, and analytics version: 1.0.0 author: Claude Office Skills category: support tags… |

## Research & knowledge（67）

| 技能 | 说明 |
|---|---|
| `academic-search` | "Search and analyze academic literature. Find papers, understand research methodologies, and synthesize academic findings for research projects." version… |
| `animation-vocabulary` | Reverse-lookup glossary that turns a vague description of a web animation or motion effect into its exact term ("the bouncy thing when a popover opens" → Pop… |
| `arbor` | Applies Arbor Hypothesis Tree Refinement to research artifacts with repeatable evaluators, including model training, agent harnesses, data synthesis and… |
| `bgpt-paper-search` | Searches BGPT scientific papers by topic or DOI and retrieves claim-level evidence extracted from full text, including experiments, reported statistics, scope… |
| `citation-management` | Comprehensive citation management for academic research. Search OpenAlex, PubMed, and Google Scholar for papers, extract accurate metadata, validate citations… |
| `cli-anything-chromadb` | >- Command-line interface for ChromaDB - A stateless CLI for managing vector database collections, documents, and semantic search. Designed for AI agents and… |
| `cli-anything-exa` | >- Agent-native CLI for Exa web search and content retrieval workflows. |
| `cli-anything-intelwatch` | >- Zero friction. Full context. Competitive intelligence, M&A due diligence, and OSINT directly from your terminal. Uses Node.js/npx. |
| `cli-anything-libreoffice` | >- Command-line interface for Libreoffice - A stateful command-line interface for document editing, producing real ODF files (ZIP archives with ... |
| `cli-anything-renderdoc` | CLI harness for RenderDoc graphics debugger capture analysis version: 0.1.0 command: cli-anything-renderdoc install: pip install cli-anything-renderdoc… |
| `cli-anything-siyuan` | SiYuan (思源笔记) CLI — manage notebooks, documents, blocks, and search your knowledge base from the terminal. |
| `company-research` | "Conduct comprehensive company research and due diligence. Analyze business model, competitive landscape, management, and market position." version: "1.0.0"… |
| `context-engineering` | Optimizes agent context setup. Use when starting a new session, when agent output quality degrades, when switching between tasks, or when you need to configure… |
| `dask` | Scales pandas, NumPy, and custom Python research workflows beyond memory or across clusters with Dask. Covers DataFrames, Arrays, Bags, Futures, chunking… |
| `deep-research` | "Conduct comprehensive research on any topic. Synthesize information from multiple angles, provide structured analysis, and generate detailed research… |
| `deploy-to-vercel` | Deploy applications and websites to Vercel. Use when the user requests deployment actions like "deploy my app", "deploy and give me the link", "push this… |
| `diffdock` | Predicts protein-small-molecule binding poses with DiffDock and DiffDock-L from PDB or sequence plus SMILES/SDF/MOL2. Covers batch docking, pose triage… |
| `doc-parser` | ">" version: "1.0" author: claude-office-skills license: MIT # Categorization category: parsing tags: - parsing - extraction - layout - docling department: All… |
| `docs-update` | Update user-facing documentation when code changes. Use when asked to update docs, review docs, handle documentation changes, run scheduled documentation… |
| `document-release` | \| Release documentation audit. Reads relevant project docs, cross-references the diff, builds a Diataxis coverage map (reference/how-to/tutorial/explanation)… |
| `documentation-and-adrs` | Records decisions and documentation, and detects when documentation has drifted from the code it describes. Use when you need to document an architecture… |
| `docusign-automation` | Automate document signing workflows, envelope management, and e-signature processes version: 1.0.0 author: Claude Office Skills category: documents tags: -… |
| `docx-manipulation` | "Create, edit, and manipulate Word documents programmatically using python-docx" version: "1.0" author: claude-office-skills license: MIT # Categorization… |
| `doko-research` | >- Iterative web research with structured synthesis and source tracking. Conducts multi-round searches via local readpage, reads and cross-references sources… |
| `doko-search` | >- Free web search using dokobot read in local mode — read search engine result pages through your real Chrome browser. No API key, no cost, no rate limits… |
| `doko-summarize` | >- Generate concise summaries of web pages with key points extraction. Reads any page via a real Chrome browser and produces structured summaries at adjustable… |
| `doko-translate` | >- Translate web page content while preserving structure and formatting. Reads any web page via a real Chrome browser and translates it section by section… |
| `exa-search` | "Searches scientific and technical web content with Exa and extracts page or PDF text from URLs in batches. Supports scholarly discovery with the publication… |
| `grill-with-docs` | A relentless interview to sharpen a plan or design, which also creates docs (ADR's and glossary) as we go. disable-model-invocation: true |
| `handoff` | Compact the current conversation into a handoff document for another agent to pick up. argument-hint: "What will the next session be used for?"… |
| `kami` | 'Typeset professional documents with Kami templates: resumes, one-pagers, white papers, letters, portfolios, slide decks, and social media cards. Use when… |
| `lead-research-assistant` | "Research company and contact information for sales outreach" version: "1.0" author: claude-office-skills license: MIT # Categorization category: sales tags: -… |
| `learn` | "Runs a six-phase research workflow from source bundle to publish-ready output. Use when researching an unfamiliar domain or compiling materials into one… |
| `liteparse` | Local document and PDF parsing that returns spatial text with bounding boxes. Use for extracting text from PDFs, DOCX, Office files, and images; running OCR on… |
| `marine-carbonate-chemistry` | Solves seawater carbonate chemistry with PyCO2SYS for chemical oceanography, ocean acidification, and marine carbon-cycle research. Use for paired total… |
| `markdown-mermaid-writing` | Writes scientific Markdown documentation and Mermaid diagrams for workflows, relationships, timelines, and schemas. Provides syntax references, document… |
| `markitdown` | Converts heterogeneous documents and selected URIs to Markdown with Microsoft MarkItDown for text analysis, search, and LLM/RAG ingestion. Covers safe local… |
| `mobile-native` | Make a web app feel native on a phone — the small CSS and meta-tag fixes that separate "a website in a browser" from something that feels installed. Covers… |
| `nature-academic-search` | "Search literature across sources, verify or manage citations, and build MeSH strategies or citation-impact audits. Use for 文献检索、引文核对、参考文献管理、严格他引 and… |
| `nature-paper-card` | "Build a structured deep-reading Paper Card for one scientific paper, analysing methods, experiment-to-claim evidence, limitations, and research ideas. Use for… |
| `nature-paper-to-patent` | "Turn research papers or inventor materials into evidence-grounded Chinese invention patent drafts and technical disclosures. Use for 技术交底书、专利撰写、现有技术对比 and… |
| `nature-paper-xray` | >- Read one supplied paper closely enough to reconstruct how its authors actually got there, rather than restating what the abstract claims. Use for 精读论文… |
| `nature-paper2ppt` | Create or improve a Chinese academic PPTX from a scientific paper or research reading notes, with source figures and speaker notes. Use for 论文做PPT、文献汇报、组会PPT… |
| `nature-paper2word` | "Compile an academic Markdown manuscript into a journal- or school-compliant Word (.docx): declared typography, native OMML equations, three-line tables… |
| `nature-reader` | "Create source-grounded Chinese-English paper readers with aligned text, figures, tables, and equations. Use for 全文翻译、中英文对照、论文精读 or source-linked questions… |
| `open-notebook` | Organizes research with the self-hosted Open Notebook alternative to NotebookLM. Supports source ingestion (PDFs, web pages, audio, video, and Office… |
| `openspec-archive-change` | Archive a completed OpenSpec change in the experimental workflow. Use when the user wants to finalize and archive a change after implementation is complete… |
| `paperclip` | Searches and reads biomedical papers, FDA/PMDA/EMA documents, clinical trials, and protein records with the GXL Paperclip CLI and Python SDK. Supports… |
| `paperzilla` | Reads projects, searches project feeds, and retrieves recommendations and canonical papers in Paperzilla through the pz CLI. Supports recent recommendations… |
| `parallel-web` | "Uses Parallel CLI for web search, URL extraction, deep research, structured data enrichment, entity discovery, and recurring web monitoring. Best for requests… |
| `pdf-to-docx` | "Convert PDF files to editable Word documents using pdf2docx" version: "1.0" author: claude-office-skills license: MIT # Categorization category: pdf tags: -… |
| `read` | "Fetches URLs and PDFs, then summarizes or returns clean Markdown; can also search the web through DeepSeek when built-in search is thin. Use when asked to… |
| `research` | Investigate a question against high-trust primary sources and capture the findings as a Markdown file in the repo. Use when the user wants a topic researched… |
| `research-lookup` | "Compiles current scholarly evidence for a scientific manuscript or research brief when the user explicitly asks to gather literature, references, background… |
| `researchwrite` | "Compose, revise, or audit research proposals, opening reports, and research plans from supporting evidence. Use for 研究计划、开题报告、科研项目申请书. Invoked as… |
| `seo-aeo-audit` | Optimize for search engine visibility, ranking, and AI citations. Use when asked to improve SEO, optimize for search, fix meta tags, add structured data, or… |
| `seo-optimizer` | "SEO strategy and optimization - keyword research, on-page SEO, technical audits, content optimization, and rank tracking" version: "1.0.0" author… |
| `slack-qa-investigate` | Investigate and answer repository questions in read-only mode. Use when asked for research-backed answers that require codebase and documentation investigation… |
| `source-driven-development` | Grounds every implementation decision in official documentation. Use when you want to verify an approach against the official docs before implementing it, or… |
| `super-deep-research` | Use when a question needs a defensible answer rather than a fast one — deep research, technology selection, "is X still current", due diligence, market or… |
| `template-engine` | "Auto-fill document templates with data - mail merge for any format" version: "1.0" author: claude-office-skills license: MIT # Categorization category… |
| `treatment-plans` | Formats and structurally validates local treatment-plan documentation after clinical decisions have already been supplied and verified by authorized licensed… |
| `troubleshooting` | Uses Chrome DevTools MCP and documentation to troubleshoot connection and target issues. Trigger this skill when list_pages, new_page, or navigate_page fail… |
| `ui-research` | Research a UI question before building — open the products, open-source components, and docs that solve it best, measure what they do (states, keyboard… |
| `venue-templates` | Prepares journal manuscripts, conference papers, research posters, and grant documents using venue-specific formatting guidance and bundled LaTeX scaffolds… |
| `verify-openspec-docs` | Fact-checks OpenSpec user documentation with a fresh-context subagent that re-runs commands and checks claims against source. Manually triggered; not part of… |
| `web-search` | "Formulate effective web search queries, analyze search results, and synthesize findings. Optimize search strategies for different types of information needs."… |

---

_技能总数: 633（按目录去重）_
_本文件由 AI 维护；**新增/删除/修改技能后必须同步**，且只列实际存在的技能_
