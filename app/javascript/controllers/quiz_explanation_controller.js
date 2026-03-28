import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["container", "body"]
  static values = {
    explanations: Object,
    locales: Array,
    activeLocale: String,
    prefix: String
  }

  connect() {
    this.handleLocaleChange = this.handleLocaleChange.bind(this)
    window.addEventListener("quiz:locale-tab-change", this.handleLocaleChange)
    this.renderExplanation(this.activeLocaleValue)
  }

  disconnect() {
    window.removeEventListener("quiz:locale-tab-change", this.handleLocaleChange)
  }

  handleLocaleChange(event) {
    if (event.detail?.prefix !== this.prefixValue) return

    const nextLocale = this.localesValue[event.detail.activeIndex]
    this.renderExplanation(nextLocale)
  }

  renderExplanation(locale) {
    const explanation = this.explanationsValue?.[locale] || ""

    this.containerTarget.classList.toggle("hidden", explanation.length === 0)
    this.bodyTarget.textContent = explanation
  }
}
