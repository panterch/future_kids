// Turbo and Stimulus, loaded on every page by application.js.
import { Turbo } from "@hotwired/turbo-rails";
import { Application } from "@hotwired/stimulus";
import MentorSchedulesController from "controllers/mentor_schedules_controller";
import NewPasswordController from "controllers/new_password_controller";
import TwoFactorNoticeController from "controllers/two_factor_notice_controller";

// frames only: global.js sets a page up on DOMContentLoaded, which would not
// fire again after a page change by Turbo Drive
Turbo.config.drive.enabled = false;

// Even so, Turbo would answer "back" over an in-page link (#journal_1) with a
// cached copy of the page, without what global.js has set up
Turbo.session.history.stop();

// An answer without the frame is another page, i.e. the login page once the
// session has expired: go there, instead of an error in the frame.
document.addEventListener("turbo:frame-missing", (event) => {
  event.preventDefault();
  window.location.assign(event.detail.response.url);
});

const application = Application.start();
application.register("mentor-schedules", MentorSchedulesController);
application.register("new-password", NewPasswordController);
application.register("two-factor-notice", TwoFactorNoticeController);
