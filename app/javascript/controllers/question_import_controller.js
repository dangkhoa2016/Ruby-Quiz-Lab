import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import consumer from "channels/consumer"

export default class extends Controller {
  static targets = ["form", "uploadStatus"]

  connect() {
    this.subscription = null
    this.subscribeToImportStatus()
  }

  disconnect() {
    this.disconnectImportStatusSubscription()
  }

  fileChanged(event) {
    const fileInput = event.target

    if (!(fileInput instanceof HTMLInputElement) || !fileInput.matches("input[data-import-file-input='true']")) {
      return
    }

    if (fileInput.files && fileInput.files.length > 0) {
      this.clearImportFlash()
      this.clearUploadStatus()
    }
  }

  submit(event) {
    const form = event.target

    if (!(form instanceof HTMLFormElement) || !form.matches("form[data-import-form='true']")) {
      return
    }

    event.preventDefault()
    event.stopImmediatePropagation()

    if (form.dataset.importSubmitting === "true") return
    if (typeof form.reportValidity === "function" && !form.reportValidity()) return

    const fileInput = form.querySelector("input[data-import-file-input='true']")
    if (!(fileInput instanceof HTMLInputElement) || !fileInput.files || fileInput.files.length === 0) {
      fileInput?.focus()
      return
    }

    this.clearImportFlash()
    this.submitImportWithProgress(form, fileInput.files[0])
  }

  clearImportFlash() {
    const flashRegion = document.getElementById("admin-flash")
    if (flashRegion) flashRegion.innerHTML = ""
  }

  clearUploadStatus() {
    if (this.hasUploadStatusTarget) {
      this.uploadStatusTarget.innerHTML = ""
    }
  }

  disconnectImportStatusSubscription() {
    if (this.subscription) {
      this.subscription.unsubscribe()
      this.subscription = null
    }
  }

  escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;")
  }

  formatBytes(value) {
    if (!value || value < 0) return "0 B"

    const units = ["B", "KB", "MB", "GB"]
    let size = value
    let unitIndex = 0

    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024
      unitIndex += 1
    }

    const precision = unitIndex === 0 ? 0 : 1
    return `${size.toFixed(precision)} ${units[unitIndex]}`
  }

  latestImportStatusRegion() {
    return document.getElementById("latest-question-import-status")
  }

  replaceLatestImportStatus(html) {
    const region = this.latestImportStatusRegion()
    if (!region || !html) return

    region.outerHTML = html
  }

  strings() {
    if (!this._strings) {
      try {
        this._strings = JSON.parse(this.element.dataset.questionImportStrings || "{}")
      } catch (_error) {
        this._strings = {}
      }
    }

    return this._strings
  }

  subscribeToImportStatus() {
    if (!this.hasFormTarget) return

    this.disconnectImportStatusSubscription()
    this.subscription = consumer.subscriptions.create(
      { channel: "QuestionImportsChannel" },
      {
        received: (data) => {
          if (!data || !data.latest_import_status_html) return
          this.replaceLatestImportStatus(data.latest_import_status_html)
        }
      }
    )
  }

  submitImportWithProgress(form, file) {
    const submitButton = form.querySelector("input[type='submit'], button[type='submit']")
    const xhr = new XMLHttpRequest()
    const csrfToken = document.querySelector("meta[name='csrf-token']")

    xhr.open("POST", form.action, true)
    xhr.setRequestHeader("Accept", "text/vnd.turbo-stream.html, text/html, application/xhtml+xml")
    xhr.setRequestHeader("X-Requested-With", "XMLHttpRequest")
    if (csrfToken) xhr.setRequestHeader("X-CSRF-Token", csrfToken.content)

    xhr.upload.addEventListener("progress", (uploadEvent) => {
      if (uploadEvent.lengthComputable) {
        this.renderUploadStatus(file, Math.round((uploadEvent.loaded / uploadEvent.total) * 100), uploadEvent.loaded, uploadEvent.total)
      } else {
        this.renderUploadStatus(file, 10, file?.size ? Math.min(file.size, 1) : 1, file?.size || 0)
      }
    })

    xhr.addEventListener("loadstart", () => {
      this.renderUploadStatus(file, 3, 0, file?.size || 0)
      form.dataset.importSubmitting = "true"
      if (submitButton instanceof HTMLElement) submitButton.disabled = true
    })

    xhr.addEventListener("load", () => {
      form.dataset.importSubmitting = "false"
      if (submitButton instanceof HTMLElement) submitButton.disabled = false

      const contentType = xhr.getResponseHeader("Content-Type") || ""

      if (xhr.responseText && contentType.includes("turbo-stream")) {
        this.clearUploadStatus()
        Turbo.renderStreamMessage(xhr.responseText)
        if (xhr.status >= 200 && xhr.status < 300) {
          form.reset()
        }
        return
      }

      if (xhr.status >= 200 && xhr.status < 400 && xhr.responseURL) {
        this.clearUploadStatus()
        Turbo.visit(xhr.responseURL)
        return
      }

      this.clearUploadStatus()
    })

    xhr.addEventListener("error", () => {
      form.dataset.importSubmitting = "false"
      if (submitButton instanceof HTMLElement) submitButton.disabled = false
      this.clearUploadStatus()
    })

    xhr.send(new FormData(form))
  }

  uploadDetail(loaded, total) {
    const uiStrings = this.strings()

    if (total > 0) {
      return (uiStrings.upload_progress || "")
        .replace("__LOADED__", this.formatBytes(loaded))
        .replace("__TOTAL__", this.formatBytes(total))
    }

    return (uiStrings.upload_progress_without_total || "")
      .replace("__LOADED__", this.formatBytes(loaded))
  }

  uploadStatusMarkup(fileName, percent, loaded, total) {
    const uiStrings = this.strings()
    const safeName = this.escapeHtml(fileName || uiStrings.select_file || "")
    const computedPercent = typeof percent === "number" ? Math.max(1, Math.min(100, percent)) : 5
    const detail = this.escapeHtml(this.uploadDetail(loaded, total))

    return "" +
      `<div class="rounded-2xl border border-sky-300/20 bg-sky-950/40 p-5 shadow-[0_24px_60px_-32px_rgba(14,116,144,0.55)]">` +
        `<div class="flex flex-wrap items-start justify-between gap-4">` +
          `<div class="min-w-0">` +
            `<div class="flex items-center gap-2">` +
              `<p class="truncate text-base font-semibold text-white">${safeName}</p>` +
              `<span class="inline-flex h-2.5 w-2.5 rounded-full bg-sky-400 animate-pulse"></span>` +
            `</div>` +
            `<p class="mt-1 text-xs text-slate-300">${this.escapeHtml(uiStrings.uploading || "")}</p>` +
            `<p class="mt-2 text-sm text-slate-200">${this.escapeHtml(uiStrings.upload_waiting || "")}</p>` +
          `</div>` +
          `<span class="inline-flex items-center gap-2 rounded-full bg-sky-500/15 px-3 py-1.5 text-xs font-semibold text-sky-200 ring-1 ring-sky-400/30">` +
            `<span class="h-2 w-2 rounded-full bg-sky-300 animate-pulse"></span>` +
            `${this.escapeHtml(uiStrings.uploading || "")}` +
          `</span>` +
        `</div>` +
        `<div class="mt-5 grid gap-3 sm:grid-cols-3">` +
          `<div class="rounded-xl border border-sky-400/40 bg-sky-400/15 px-3 py-3 text-sky-100">` +
            `<p class="text-[11px] uppercase tracking-[0.18em] text-current/70">${this.escapeHtml(uiStrings.uploading || "")}</p>` +
            `<p class="mt-1 text-sm font-semibold">${this.escapeHtml(uiStrings.active || "")}</p>` +
          `</div>` +
          `<div class="rounded-xl border border-white/10 bg-slate-900/70 px-3 py-3 text-slate-400">` +
            `<p class="text-[11px] uppercase tracking-[0.18em] text-current/70">${this.escapeHtml(uiStrings.validating || "")}</p>` +
            `<p class="mt-1 text-sm font-semibold">${this.escapeHtml(uiStrings.pending || "")}</p>` +
          `</div>` +
          `<div class="rounded-xl border border-white/10 bg-slate-900/70 px-3 py-3 text-slate-400">` +
            `<p class="text-[11px] uppercase tracking-[0.18em] text-current/70">${this.escapeHtml(uiStrings.saving || "")}</p>` +
            `<p class="mt-1 text-sm font-semibold">${this.escapeHtml(uiStrings.pending || "")}</p>` +
          `</div>` +
        `</div>` +
        `<div class="mt-5 overflow-hidden rounded-full bg-slate-950/70 p-1 shadow-inner shadow-slate-950/60">` +
          `<div class="relative h-3 rounded-full bg-gradient-to-r from-sky-500 via-cyan-400 to-emerald-400 transition-all duration-150" style="width: ${computedPercent}%"></div>` +
        `</div>` +
        `<div class="mt-2 flex items-center justify-between gap-4 text-xs text-slate-300">` +
          `<span>${this.escapeHtml(uiStrings.overall || "")}</span>` +
          `<span class="font-semibold text-white">${computedPercent}%</span>` +
        `</div>` +
        `<div class="mt-4 rounded-xl bg-slate-900/70 px-3 py-3 ring-1 ring-white/5">` +
          `<p class="text-[11px] uppercase tracking-[0.18em] text-slate-400">${this.escapeHtml(uiStrings.detail_label || "")}</p>` +
          `<p class="mt-1 text-sm font-semibold text-sky-100">${detail}</p>` +
        `</div>` +
      `</div>`
  }

  renderUploadStatus(file, percent, loaded, total) {
    if (!this.hasUploadStatusTarget) return

    this.uploadStatusTarget.innerHTML = this.uploadStatusMarkup(file?.name, percent, loaded || 0, total || 0)
  }
}