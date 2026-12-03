# Clarity — Cashless Claims Copilot

A locally running claims-intake and reviewer workflow demo. It includes a responsive web UI, a PowerShell HTTP API, persistent JSON-backed claim/audit state, synthetic claim documents, and explainable extraction and rule checks. It does not need Node.js or Python.

## Run it

Requirements: Windows PowerShell 5.1 and a modern browser. OpenAI API access is optional and requires your own API key; local rules work without it. Scanned-PDF OCR uses Poppler and Tesseract.

1. Open PowerShell in this project folder.
2. To use OpenAI, copy `.env.example` to `.env`, add your key, and enable sharing as described under **OpenAI setup**. You can instead use local Ollama or run deterministic checks without a model.
3. Run `.\run-demo.ps1`. If script execution is restricted, use `powershell -ExecutionPolicy Bypass -File .\run-demo.ps1`.
4. The app opens at `http://127.0.0.1:8765`. Keep the server PowerShell window open while using it.
5. Choose **Run guided demo** from the overview. It submits four synthetic packet documents to the selected claim through the local API.
6. The app opens the reviewer screen after analysis. Inspect extracted fields, cited policy evidence, missing-document checks, billing flags, and the illustrative length-of-stay screen. Use **View file** to reopen an uploaded original.
7. Add a reviewer note and choose **Approve**, **Query hospital**, or **Reject**. Status, owner, pending action, delay reason, note, and activity are saved locally.
8. Use **Policy & rules → Reset demo data** to restore the five synthetic starter cases and clear saved uploads.
9. Use the moon/sun button in the top bar to switch between light and dark themes. Your choice is saved in this browser.

Uploaded originals are saved locally under `data/uploads/` so reviewers can preview or download them later. The Documents page shows the selected claim’s saved originals; choose **Preview** to open PDFs, images, and text files, or download the original. Claim state, extracted fields, file metadata, and audit events are stored under `data/claims.json`. The entire `data/` folder is excluded from Git. Do not upload real patient or health documents.

## What actually runs

- **Backend:** `server.ps1` serves the UI and JSON API on `127.0.0.1` only. It supports health, initialize/reset, claim listing/creation, document analysis, and reviewer-decision endpoints.
- **Document extraction:** TXT, Markdown, CSV, JSON, DOCX and XLSX are parsed locally. PDFs use Poppler's `pdftotext` when installed, with a built-in fallback for simple text PDFs. Scanned PDFs can be rasterized with Poppler and OCR'd with Tesseract (up to the first eight pages). Original uploads remain available from the Documents page and reviewer screen. Unreadable/encrypted files are explicitly marked for manual review.
- **AI assistance:** OpenAI can extract candidate fields from parsed/OCR text and produce a reviewer-only evidence brief. Candidate fields do not overwrite locally extracted values. AI findings can cite only source identifiers provided by the server; returned citations are checked against uploaded documents and policy clauses. AI never decides coverage, medical necessity, fraud, payment, or final approval/rejection. OpenAI is optional; deterministic parsing and rules remain available if it is not configured.
- **Policy checks:** uploaded wording is split into labelled `Section`, `Clause`, and `Schedule` entries. The matching text and source label are shown. Waiting-period dates and stated monetary caps are compared when enough evidence exists. Network schedules, room categories, exclusions, or other missing evidence are surfaced for human verification—not silently assumed. The sample policy is synthetic, not a real insurer contract.
- **Completeness and billing:** discharge summary, itemized bill, investigation reports, and policy wording are required for this demo workflow. Pharmacy/implant invoices may be requested as supporting documents. The backend checks mismatched patient/provider/amount fields, repeated lines within each bill, bill-total differences, and illustrative amount ranges. Flags never automatically reject a claim.
- **Length of stay / medical necessity:** admission/discharge dates are compared with a small illustrative procedure table. It is not a validated clinical guideline and cannot establish medical necessity; those decisions remain with a qualified reviewer.
- **Reviewer workflow:** decisions are API requests. Each updates server-side status/owner/pending action and appends an audit event; optional reviewer notes are retained in the local audit record.

## OpenAI setup

Copy `.env.example` to `.env` (the `.env` file is excluded from Git) and fill in:

```dotenv
OPENAI_API_KEY=put_your_key_here
CLARITY_AI_PROVIDER=openai
CLARITY_OPENAI_MODEL=gpt-4.1-mini
CLARITY_OPENAI_ALLOW_DOCUMENTS=true
```

Replace `put_your_key_here` with your own API key. Keep `CLARITY_OPENAI_ALLOW_DOCUMENTS=false` until you agree to send claim-document text to OpenAI. Save `.env`, stop any already-running server with **Ctrl+C**, then run `.\run-demo.ps1`. Both the launcher and server load this file automatically. Do not share the file or add it to Git; the API key is not stored in the browser or claim database.

OpenAI calls use the configured model through the OpenAI Responses API with structured JSON output and response storage disabled. API usage may incur charges; check your account limits and current model pricing. The sidebar distinguishes configuration from a confirmed model response: the first analysis tests connectivity, and a failed request is shown while local extraction and rules continue. Analysis screens show which model ran, which fields it supplied, and whether reviewer assistance succeeded. The displayed **rule signal** is calculated as `96 - 9 per missing required document - 12 per flag` (minus 8 if the procedure is missing), clamped to 35–98. It is a demo heuristic, not a calibrated probability, medical assessment, or coverage likelihood.

When OpenAI is enabled, extracted document text is sent to OpenAI for candidate extraction and a reviewer-assistance brief. Sensitive identifiers are removed from the review brief where possible, but uploaded files can still contain personal or health information. Use synthetic data for this demo unless your organization has approved this external processing and the relevant consent, privacy, and contractual requirements. The prompt treats documents as untrusted evidence. Only findings whose evidence IDs or policy references match server-provided sources are displayed. API failures are surfaced in the analysis and audit trail; deterministic checks remain active.

The AI brief suggests a next review action and highlights evidence gaps; it does not decide claim eligibility, medical necessity, fraud, amount payable, or approve/reject. A qualified human reviewer remains responsible for all consequential decisions. The included sample policy and stay ranges are synthetic, and the stay table is not a validated clinical guideline.

To use local Ollama instead, install it and pull `qwen2.5:3b`, then set `CLARITY_AI_PROVIDER=ollama` (or leave OpenAI unconfigured) before launching. Set `CLARITY_AI_MODEL` to select a different local model. To disable external processing, remove `OPENAI_API_KEY`, unset `CLARITY_OPENAI_ALLOW_DOCUMENTS`, or select `CLARITY_AI_PROVIDER=ollama`.

For OCR of scanned PDFs and images, install the free local tools:

```powershell
winget install --id oschwartz10612.Poppler --exact
winget install --id tesseract-ocr.tesseract --exact
```

OCR output is then passed to the same local AI and rule pipeline. Tesseract is OCR, not a language model. Handwriting recognition and multilingual voice are not implemented.

## API quick check

While the server is running:

```powershell
Invoke-RestMethod http://127.0.0.1:8765/api/health
Invoke-RestMethod http://127.0.0.1:8765/api/claims
```

API routes include `GET /api/health`, `GET /api/claims`, `GET /api/files`, `GET /api/files/{id}/content`, `POST /api/initialize`, `POST /api/reset`, `POST /api/claims`, `POST /api/analyze`, and `POST /api/claims/{id}/review`.

## Judge-ready walkthrough and boundaries

1. Select **Run guided demo**. This sends the four sample files through the actual backend.
2. Open any uploaded source in Documents or from the reviewer screen; PDF, image, and text previews use the original locally saved file.
3. Point out the structured patient, provider, procedure, admission/discharge dates, policy start date, amount, and parsed bill lines. Field provenance identifies local parsing, OpenAI, or Ollama.
4. Show the exact policy source clauses and the visible date calculation. The waiting-period check cites policy start and admission dates; the stay check shows admission-to-discharge dates. The network schedule and implant cap are synthetic examples. Room category still needs bill evidence.
5. Show the duplicate consumables line, missing pharmacy invoice, and the stay-range screen. Explain that flags are investigation prompts—not fraud findings or automatic denials.
6. Record a reviewer note, then query the hospital (or approve/reject) and show the new owner, pending action, delay reason, and activity trail.

Likely judge questions:

- **How is AI used?** When enabled, OpenAI extracts candidate fields and drafts a reviewer-only evidence brief from the packet. Field provenance and source citations are visible; the backend rejects unsupported citations. Deterministic rules remain separate and humans make all final decisions. Ollama can be selected as a local extraction-only alternative.
- **Does it decide medical necessity or fraud?** No. It highlights evidence for a human reviewer. The LOS table is illustrative, not a clinical guideline.
- **How are policy references grounded?** They come from headings and text in the uploaded policy document. Without policy wording or required facts, the analysis says verification is needed instead of using a built-in fallback policy.
- **What is persisted?** Claim fields, analysis results, file metadata, reviewer notes, and activity are stored in `data/claims.json`; original uploads are kept under the ignored `data/uploads/` folder so they can be reopened. Both remain local. Use synthetic documents only.
- **How representative is the data?** Five synthetic scenario claims and one four-document sample packet are included. They are demo fixtures, not a public-policy corpus or real member records.

## Demo documents

`sample-documents/` contains the synthetic discharge summary, itemized bill, investigation report, and policy wording used by **Run guided demo**. The intentionally repeated hospital-consumables charge demonstrates duplicate-line review.

## GitHub repository and Pages preview

The source is published at [Vignesh2580/clarity-cashless-claims-copilot](https://github.com/Vignesh2580/clarity-cashless-claims-copilot). A GitHub Actions workflow publishes only `index.html` and the synthetic `sample-documents/` folder to GitHub Pages. After Pages is enabled for GitHub Actions in the repository settings, the preview is available at:

`https://vignesh2580.github.io/clarity-cashless-claims-copilot/`

The hosted preview is an interactive, browser-only walkthrough with fixed synthetic example results. It does not run the PowerShell API, perform live document extraction, make OpenAI/Ollama requests, accept real uploads, or persist reviewer changes. The UI labels these boundaries. For real file analysis, optional AI assistance, and persistent claim/audit state, run `.\run-demo.ps1` locally as described above.

The GitHub Pages workflow intentionally excludes the backend, environment templates, and local data. Never publish real claim packets, patient details, credentials, or insurer documents.

## Production boundary

This is a hackathon prototype with synthetic policy wording and demo reference ranges. It is not connected to a hospital, insurer, payment system, or validated clinical guideline. Production use requires approved policy sources, clinical validation, security review, authentication/authorization, encryption, consent and retention controls, and human oversight.
