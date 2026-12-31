import { Controller } from "@hotwired/stimulus";

const ONE_MONTH = 30 * 24 * 60 * 60;

// The card for users without two-factor authentication: the
// server leaves it out while the cookie exists
// (TwoFactorHelper#two_factor_notice?).
export default class extends Controller {
  hide() {
    document.cookie = `hide_two_factor_notice=1; max-age=${ONE_MONTH}; path=/; samesite=lax`;
    this.element.remove();
  }
}
