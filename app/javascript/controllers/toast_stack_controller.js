import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["item"]
  static values = {
    exitDuration: { type: Number, default: 260 }
  }

  connect() {
    this.boundHideToast = this.hideToast.bind(this)
  }

  disconnect() {
    this.itemTargets.forEach((item) => this.clearHideTimeout(item))
  }

  itemTargetConnected(item) {
    this.setupItem(item)
  }

  close(event) {
    event.preventDefault()

    const toast = event.currentTarget.closest("[data-toast-stack-target='item']")
    if (!toast) return

    this.hideToast(toast)
  }

  setupItem(item) {
    if (!item || item.dataset.toastInitialized === "1") return

    item.dataset.toastInitialized = "1"
    requestAnimationFrame(() => {
      item.classList.remove("opacity-0", "translate-x-8")
      item.classList.add("opacity-100", "translate-x-0")
    })

    const delay = Number.parseInt(item.dataset.toastDelay || "5000", 10)
    item.__toastHideTimeoutId = window.setTimeout(() => {
      this.hideToast(item)
    }, Number.isNaN(delay) ? 5000 : delay)
  }

  hideToast(item) {
    if (!item || item.dataset.toastClosing === "1") return

    item.dataset.toastClosing = "1"
    this.clearHideTimeout(item)
    item.classList.remove("opacity-100", "translate-x-0")
    item.classList.add("opacity-0", "translate-x-8")

    window.setTimeout(() => {
      item.remove()
    }, this.exitDurationValue)
  }

  clearHideTimeout(item) {
    if (!item?.__toastHideTimeoutId) return

    window.clearTimeout(item.__toastHideTimeoutId)
    item.__toastHideTimeoutId = null
  }
}
