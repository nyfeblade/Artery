// No real accounts or vault integration. The test form never submits to the network.
document.documentElement.dataset.arteryExtension = 'loaded'
const form = document.querySelector('#fixture-signin[data-artery-test]')
if (form && location.hostname === '127.0.0.1' && location.pathname === '/signin') {
  ;(async () => {
    try {
      const stored = await browser.storage.local.get('opened')
      await browser.storage.local.set({opened: true})
      const result = await browser.storage.local.get('opened')
      document.documentElement.dataset.fixtureStorage = result.opened
        ? (stored.opened ? 'existing' : 'fresh') : 'no-write'
    } catch {
      document.documentElement.dataset.fixtureStorage = 'unavailable'
    }
  })()
  const submit = name => {
    form.elements.username.value = name + '@example.invalid'
    form.elements.password.value = 'demo-' + name
    form.requestSubmit()
  }
  browser.runtime.onMessage.addListener((message, sender, reply) => {
    const choice = message?.fixtureAccount
    if (window !== top || sender.id !== browser.runtime.id ||
        sender.url !== browser.runtime.getURL('popup.html') || message?.fixtureURL !== location.href ||
        !form.isConnected || !['art', 'studio'].includes(choice)) return
    submit(choice)
    reply(true)
  })
  for (const name of ['art', 'studio']) {
    const button = document.createElement('button')
    button.id = 'demo-' + name
    button.type = 'button'
    button.textContent = 'Continue as ' + name
    button.addEventListener('click', () => submit(name))
    form.append(button)
  }
}
