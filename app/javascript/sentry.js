// Sentry in the browser: JavaScript errors and page-load tracing (Web Vitals,
// load times of images and other resources). window.Sentry is Sentry's
// browser bundle (vendor/javascript/sentry.tracing.min.js), which the layout
// loads together with the meta tag below only when SENTRY_DSN is set, see
// config/initializers/sentry.rb.
//
// The bundle is bundle.tracing.min.js from Sentry's CDN
// (https://browser.sentry-cdn.com/<version>/bundle.tracing.min.js, version
// in its first line), with the sourceMappingURL comment at its end removed,
// as the map isn't vendored.
//
// The page load continues the trace of the request that rendered the page
// (sentry-trace/baggage meta tags), so the server decides whether it is
// sampled, and browser and server show up as one trace.
const config = document.querySelector('meta[name="sentry"]');

if (config && window.Sentry) {
  window.Sentry.init({
    dsn: config.dataset.dsn,
    environment: config.dataset.environment,
    release: config.dataset.release || undefined,
    // URLs without query strings (e.g. index filter values), as on the server
    dataCollection: { urlQueryParams: false },
    integrations: [window.Sentry.browserTracingIntegration()],
    // for page loads and navigations that don't continue a server trace
    tracesSampleRate: 1.0,
    // Safari rejects the promises of a skipped cross-document view transition
    // (the crossfade in application.scss) without anything we could catch;
    // the navigation itself works, only the fade is skipped.
    ignoreErrors: [/Skipping view transition/, /Zotero Connector/],
    // the signed-in user, only id and role (see the layout)
    initialScope: config.dataset.userId
      ? { user: { id: config.dataset.userId }, tags: { role: config.dataset.userRole } }
      : {},
  });
}
