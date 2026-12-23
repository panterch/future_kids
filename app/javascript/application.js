// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails

// first, so that errors of the other modules are reported
import "sentry";
import Rails from "@rails/ujs";
import "global";
import "hotwire";

Rails.start();
