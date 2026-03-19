import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["hidden", "triggerLabel", "panel", "search", "options", "loading", "empty", "placeholder", "clear"]
  static values = {
    url: String
  }

  connect() {
    this.page = 1
    this.hasNext = true
    this.loading = false
    this.hasLoadedOnce = false
    this.query = ""
    this.searchDebounceTimer = null

    this.handleClickOutside = this.handleClickOutside.bind(this)
    document.addEventListener("click", this.handleClickOutside)
    this.syncClearVisibility()
  }

  disconnect() {
    document.removeEventListener("click", this.handleClickOutside)
    if (this.searchDebounceTimer) {
      clearTimeout(this.searchDebounceTimer)
    }
  }

  toggle(event) {
    event.preventDefault()

    if (this.panelTarget.classList.contains("hidden")) {
      this.openPanel()
    } else {
      this.closePanel()
    }
  }

  openPanel() {
    this.panelTarget.classList.remove("hidden")

    if (!this.hasLoadedOnce) {
      this.resetAndFetchOptions()
    }

    if (this.hasSearchTarget) {
      this.searchTarget.focus()
    }
  }

  closePanel() {
    this.panelTarget.classList.add("hidden")
  }

  handleClickOutside(event) {
    if (!this.element.contains(event.target)) {
      this.closePanel()
    }
  }

  onSearch() {
    if (this.searchDebounceTimer) {
      clearTimeout(this.searchDebounceTimer)
    }

    this.searchDebounceTimer = setTimeout(() => {
      this.query = this.searchTarget.value.trim()
      this.syncClearVisibility()
      this.resetAndFetchOptions()
    }, 250)
  }

  onScroll() {
    if (this.loading || !this.hasNext) {
      return
    }

    const el = this.optionsTarget
    const nearBottom = el.scrollTop + el.clientHeight >= el.scrollHeight - 24
    if (nearBottom) {
      this.fetchOptions()
    }
  }

  clearSelection(event) {
    event.preventDefault()

    this.hiddenTarget.value = ""
    this.triggerLabelTarget.textContent = this.placeholderTarget.textContent
    this.triggerLabelTarget.classList.add("text-gray-400", "dark:text-gray-500")
    this.triggerLabelTarget.classList.remove("text-gray-900", "dark:text-gray-100")

    this.syncSelectedOptionStyles()
    this.syncClearVisibility()
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.closePanel()
  }

  resetAndFetchOptions() {
    this.page = 1
    this.hasNext = true
    this.hasLoadedOnce = true
    this.optionsTarget.innerHTML = ""
    this.hideEmptyState()
    this.fetchOptions()
  }

  async fetchOptions() {
    if (this.loading || !this.hasNext) {
      return
    }

    this.loading = true
    this.showLoadingState()

    try {
      const url = new URL(this.urlValue, window.location.origin)
      url.searchParams.set("page", String(this.page))
      if (this.query.length > 0) {
        url.searchParams.set("q", this.query)
      }

      const response = await fetch(url.toString(), {
        headers: {
          Accept: "application/json"
        }
      })

      if (!response.ok) {
        throw new Error("Failed to load options")
      }

      const payload = await response.json()
      const items = Array.isArray(payload.items) ? payload.items : []

      if (items.length === 0 && this.page === 1) {
        this.showEmptyState()
      } else {
        this.hideEmptyState()
        items.forEach((item) => this.appendOption(item))
      }

      const nextPage = payload.pagination?.next_page
      this.hasNext = Boolean(nextPage)
      this.page = this.hasNext ? Number(nextPage) : this.page + 1
    } catch (_error) {
      if (this.page === 1) {
        this.showEmptyState()
      }
    } finally {
      this.loading = false
      this.hideLoadingState()
    }
  }

  appendOption(item) {
    const optionButton = document.createElement("button")
    optionButton.type = "button"
    optionButton.className = "w-full px-3 py-2 text-left text-sm text-gray-700 hover:bg-indigo-50 hover:text-indigo-700 dark:text-gray-200 dark:hover:bg-indigo-900/30 dark:hover:text-indigo-300 transition-colors"
    optionButton.dataset.optionValue = String(item.id)
    optionButton.textContent = item.text

    optionButton.addEventListener("click", () => {
      this.selectOption(item)
    })

    this.optionsTarget.appendChild(optionButton)
    this.syncSelectedOptionStyles()
  }

  selectOption(item) {
    this.hiddenTarget.value = String(item.id)
    this.triggerLabelTarget.textContent = item.text
    this.triggerLabelTarget.classList.remove("text-gray-400", "dark:text-gray-500")
    this.triggerLabelTarget.classList.add("text-gray-900", "dark:text-gray-100")

    this.syncSelectedOptionStyles()
    this.syncClearVisibility()
    this.hiddenTarget.dispatchEvent(new Event("change", { bubbles: true }))
    this.closePanel()
  }

  syncClearVisibility() {
    if (!this.hasClearTarget) {
      return
    }

    const hasSelection = this.hiddenTarget.value.trim().length > 0
    const hasQuery = this.query.trim().length > 0
    const shouldShow = hasSelection && !hasQuery

    this.clearTarget.classList.toggle("hidden", !shouldShow)
  }

  syncSelectedOptionStyles() {
    const selectedValue = this.hiddenTarget.value

    this.optionsTarget.querySelectorAll("[data-option-value]").forEach((option) => {
      const isSelected = option.dataset.optionValue === selectedValue
      option.classList.toggle("bg-indigo-100", isSelected)
      option.classList.toggle("text-indigo-700", isSelected)
      option.classList.toggle("dark:bg-indigo-900/50", isSelected)
      option.classList.toggle("dark:text-indigo-300", isSelected)
    })
  }

  showLoadingState() {
    this.loadingTarget.classList.remove("hidden")
  }

  hideLoadingState() {
    this.loadingTarget.classList.add("hidden")
  }

  showEmptyState() {
    this.emptyTarget.classList.remove("hidden")
  }

  hideEmptyState() {
    this.emptyTarget.classList.add("hidden")
  }
}
