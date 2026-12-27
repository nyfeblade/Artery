// Synthetic fixture only. A deliberate click passes a choice to the
// top frame. No password, field value or page text enters this popup.
;(async () => {
  const tabs = await browser.tabs.query({active: true, currentWindow: true})
  if (tabs.length !== 1 || !Number.isInteger(tabs[0].id)) throw Error()
  const tab = tabs[0]
  const site = new URL(tab.url)
  if (site.protocol !== 'http:' || site.hostname !== '127.0.0.1' || site.pathname !== '/signin') throw Error()
  const buttons = document.querySelectorAll('button')
  for (const button of buttons) {
    button.disabled = false
    button.addEventListener('click', async event => {
      if (!event.isTrusted) return
      for (const other of buttons) other.disabled = true
      try {
        const reply = await browser.tabs.sendMessage(tab.id,
          {fixtureAccount: button.dataset.account, fixtureURL: tab.url}, {frameId: 0})
        document.title = reply === true ? 'Choice delivered' : 'Choice declined'
      } catch { document.title = 'Delivery failed' }
    }, {once: true})
  }
  document.title = 'Fixture accounts'
})().catch(() => { document.title = 'No matching tab' })
