# frozen_string_literal: true

# Pin npm packages by running ./bin/importmap

pin 'application'
pin 'sentry'
pin 'global'
pin 'theme'
pin 'treeview'

# Vendored from the bootstrap/popper_js gems (see vendor/javascript/), patched
# by hand to be real ES modules, as importmap-rails does no transformation --
# needed on every page for the navbar's collapse/dropdown, so preload: true.
pin 'popper', preload: true
pin 'bootstrap', preload: true

# actionview's own rails-ujs.esm.js -- a genuine ES module, no UMD patching
# needed (unlike the bootstrap files above). Named rails_ujs_esm.js, not
# rails-ujs.js: actionview also ships a classic-script rails-ujs.js on the
# asset load path, and that logical filename would collide and win over ours.
pin '@rails/ujs', to: 'rails_ujs_esm.js'

# Turbo and Stimulus, see app/javascript/hotwire.js
pin 'hotwire'
pin '@hotwired/turbo-rails', to: 'turbo.min.js'
pin '@hotwired/stimulus', to: 'stimulus.min.js'
pin_all_from 'app/javascript/controllers', under: 'controllers'
