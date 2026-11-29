# frozen_string_literal: true

# Pin npm packages by running ./bin/importmap

pin 'application'
pin 'sentry'
pin 'global'
pin 'theme'
pin 'treeview'

# Vendored from the bootstrap/popper_js gems (see vendor/javascript/), same
# hand-patched-to-be-a-real-ES-module treatment as the react-* pins below --
# needed on every page for the navbar's collapse/dropdown, so preload: true.
pin 'popper', preload: true
pin 'bootstrap', preload: true

# actionview's own rails-ujs.esm.js -- a genuine ES module, no UMD patching
# needed (unlike the react-* files below). Named rails_ujs_esm.js, not
# rails-ujs.js: actionview also ships a classic-script rails-ujs.js on the
# asset load path, and that logical filename would collide and win over ours.
pin '@rails/ujs', to: 'rails_ujs_esm.js'

# Only used by the kid/mentor schedules page (show_kid_mentors_schedules.html.haml).
# preload: false keeps these off every other page's modulepreload tags --
# application.js dynamic-imports them on demand instead.
#
# react/classnames/react-input-autosize/react-select are vendored by hand
# (react-rails gem's React bundle and the upstream releases), not npm. Each
# file has a small patch appended/applied on top of the unmodified library
# code to make it a real ES module (see git history for the exact diff):
# importmap-rails does no bundling/transformation, so these need to be
# loadable as native ES modules as-is.
pin 'kid_mentor_schedules', preload: false
pin 'htm', preload: false # @3.1.1
pin 'react', to: Rails.env.production? ? 'react.production.js' : 'react.development.js', preload: false
pin 'classnames', preload: false
pin 'react-input-autosize', preload: false
pin 'react-select', preload: false
