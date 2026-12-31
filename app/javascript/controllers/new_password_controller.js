import { Controller } from "@hotwired/stimulus";

const RECOMMENDED = 12;

// Hints while typing a new password (users/_new_password_inputs): how long it
// is (one line per required character, red until there are enough, then green)
// and whether the confirmation is the same. The server checks both again, and
// whether it is a leaked password, when the form is saved.
export default class extends Controller {
  static targets = ["password", "line", "text", "confirmation", "match"];

  // also for what the browser has kept or filled in
  connect() {
    this.update();
  }

  update() {
    this.showLength();
    this.showMatch();
  }

  showLength() {
    const minimum = this.lineTargets.length;
    const length = [...this.passwordTarget.value].length;
    this.lineTargets.forEach((line, index) => {
      line.classList.toggle("short", index < length && length < minimum);
      line.classList.toggle("enough", length >= minimum);
    });
    this.textTarget.textContent = this.lengthText(length, minimum);
  }

  lengthText(length, minimum) {
    if (length === 0) return `Mindestens ${minimum} Zeichen`;
    if (length < minimum) return `Noch ${minimum - length} Zeichen`;
    if (length < RECOMMENDED) return `Lang genug. Noch besser sind ${RECOMMENDED} oder mehr Zeichen.`;
    return "Gute Länge";
  }

  // nothing until something is typed in the confirmation
  showMatch() {
    const confirmation = this.confirmationTarget.value;
    const same = confirmation === this.passwordTarget.value;
    this.matchTarget.classList.toggle("text-success", same);
    this.matchTarget.classList.toggle("text-danger", !same);
    this.matchTarget.textContent = confirmation && (same ? "Stimmt überein" : "Stimmt noch nicht überein");
  }
}
