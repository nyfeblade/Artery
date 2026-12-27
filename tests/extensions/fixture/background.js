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
