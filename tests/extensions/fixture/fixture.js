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
  // Acknowledge only the receipt issued by this document for this step.
  // Never write a URL, an account name or any field content into storage.
  const pending = new Map()
  function acknowledge(reply, event) {
    const receipt = crypto.randomUUID()
    pending.set(receipt, {event, url: location.href})
    reply(receipt)
  }
  browser.storage.onChanged.addListener((changes, area) => {
    const receipt = changes.receipt?.newValue
    if (area !== 'local' || !pending.has(receipt)) return
    const {event, url} = pending.get(receipt)
    pending.delete(receipt)
    if (form.isConnected && location.href === url) form.dispatchEvent(new Event(event))
  })
  let fills = 0
  browser.runtime.onMessage.addListener((message, sender, reply) => {
    if (window === top && sender.id === browser.runtime.id &&
        message?.fixtureRoute === location.href &&
        (['#email', '#password'].includes(location.hash) || location.search === '?locked')) {
      acknowledge(reply, 'fixture-route')
      return
    }
    if (message?.fixtureLocked === true && window === top && sender.id === browser.runtime.id &&
        message.fixtureURL === location.href && location.search === '?locked') {
      acknowledge(reply, 'fixture-locked')
      return
    }
    if (message?.fixtureFill === true && window === top && sender.id === browser.runtime.id &&
        message.fixtureURL === location.href && form.isConnected && document.forms.length === 1) {
      // The loopback fixture replaces the first step without loading a new document.
      if (location.hash) {
        const field = form.elements[0]
        if (form.elements.length !== 1 || field.value) return
        if (location.hash === '#email' && field.name === 'username') field.value = 'art@example.invalid'
        else if (location.hash === '#password' && field.type === 'password') field.value = 'demo-art'
        else return
        acknowledge(reply, 'fixture-step')
        return
      }
      const name = ['art', 'studio'][fills++ % 2]
      form.elements.username.value = name + '@example.invalid'
      form.elements.password.value = 'demo-' + name
      acknowledge(reply, 'fixture-fill')
      return
    }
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
