// Turbo and Stimulus for the kid/mentor schedules page
// (show_kid_mentors_schedules.html.haml), the only page that uses them.
import { Turbo } from "@hotwired/turbo-rails";
import { Application } from "@hotwired/stimulus";
import AutosubmitController from "controllers/autosubmit_controller";
import MentorPickerController from "controllers/mentor_picker_controller";

// frames only: global.js sets a page up on DOMContentLoaded, which would not
// fire again after a page change by Turbo Drive
Turbo.config.drive.enabled = false;

// An answer without the frame is another page, i.e. the login page once the
// session has expired: load it as a whole, instead of an error in the frame.
document.addEventListener("turbo:frame-missing", (event) => {
  event.preventDefault();
  window.location.reload();
});

const application = Application.start();
application.register("autosubmit", AutosubmitController);
application.register("mentor-picker", MentorPickerController);
