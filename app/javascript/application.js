// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails

// first, so that errors of the other modules are reported
import "sentry";
import Rails from "@rails/ujs";
import "global";

Rails.start();

// Turbo and Stimulus are only used by the kid/mentor schedules page (see
// show_kid_mentors_schedules.html.haml) -- load them on demand instead of on
// every page.
if (document.getElementById("kid-mentor-schedules")) {
  import("mentor_schedules")
    .catch((error) => console.error("[mentor_schedules] failed to load:", error));
}
