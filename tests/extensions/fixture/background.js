// Signed-out sample for the Blood host. Check the browser's actual command
// and tab APIs, using only fixed test identities on the local fixture.
browser.commands.onCommand.addListener(async name => {
  if (name !== 'autofill_login') return
  const tabs = await browser.tabs.query({active: true, currentWindow: true})
  if (tabs.length !== 1 || !Number.isInteger(tabs[0].id)) return
  const tab = tabs[0]
  const site = new URL(tab.url)
  if (site.protocol !== 'http:' || site.hostname !== '127.0.0.1' || site.pathname !== '/signin') return
  const locked = site.search === '?locked'
  await browser.tabs.sendMessage(tab.id, {
    fixtureFill: !locked, fixtureLocked: locked, fixtureURL: tab.url
  }, {frameId: 0})
})

// A provider needs a route change event to reset its account suggestions.
// Acknowledge only the two synthetic steps without touching the form.
browser.tabs.onUpdated.addListener(async (id, changes, tab) => {
  if (!changes.url || tab.url !== changes.url) return
  const url = new URL(changes.url)
  if (url.protocol !== 'http:' || url.hostname !== '127.0.0.1' ||
      url.pathname !== '/signin' || url.search || !['#email', '#password'].includes(url.hash)) return
  await browser.tabs.sendMessage(id, {fixtureRoute: tab.url}, {frameId: 0})
})
