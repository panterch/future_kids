import { Controller } from "@hotwired/stimulus";

// lower case and without accents, so that "muller" finds "Müller"
const normalize = (text) => text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase().trim();

// The filters and the mentor picker of the kid/mentor schedules page. Picking
// and removing a mentor are submit buttons and need no script.
export default class extends Controller {
  static targets = ["search", "menu", "option", "empty", "remove"];

  submitFilters(event) {
    event.currentTarget.requestSubmit();
  }

  // The menu of the picker: opening, searching and the keyboard
  toggle(event) {
    if (event.target.closest("button, a")) return;
    const open = this.menuTarget.hidden || event.target === this.searchTarget;
    this.searchTarget.focus();
    this.menuTarget.hidden = !open;
  }

  filter() {
    const term = normalize(this.searchTarget.value);
    this.optionTargets.forEach((option) => {
      option.hidden = !normalize(option.textContent).includes(term);
    });
    this.emptyTarget.hidden = this.visibleOptions.length > 0;
    this.menuTarget.hidden = false;
  }

  navigate(event) {
    const searching = event.target === this.searchTarget;
    switch (event.key) {
      case "ArrowDown":
      case "ArrowUp":
        event.preventDefault();
        this.focusOption(event.key === "ArrowDown" ? 1 : -1);
        break;
      case "Escape":
        this.searchTarget.focus();
        this.menuTarget.hidden = true;
        break;
      case "Enter":
        if (searching && !this.menuTarget.hidden) this.visibleOptions[0]?.click();
        break;
      case "Backspace":
        if (searching && this.searchTarget.value === "") this.removeTargets.at(-1)?.click();
        break;
    }
  }

  // moves the focus through the search field and the options, in a circle
  focusOption(step) {
    this.menuTarget.hidden = false;
    const stops = [this.searchTarget, ...this.visibleOptions];
    const index = stops.indexOf(document.activeElement);
    stops.at((index + step) % stops.length).focus();
  }

  // Safari does not focus a clicked button: without this, the search field
  // would lose the focus and close the menu before the click arrives
  keepFocus(event) {
    event.preventDefault();
  }

  closeUnlessFocused(event) {
    if (!event.currentTarget.contains(event.relatedTarget)) this.menuTarget.hidden = true;
  }

  get visibleOptions() {
    return this.optionTargets.filter((option) => !option.hidden);
  }
}
