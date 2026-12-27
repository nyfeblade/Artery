const $ = id => document.getElementById(id)
const fields = [...document.querySelectorAll('copy-field')]
const metadata = [...document.querySelectorAll('[data-meta]')]
for (const box of metadata) box.value = config.settings[box.dataset.meta]
const plain = text => text.replace(/[\x00-\x1f]+/g, ' ').replace(/\u200b/g,'').trim()
function values() {
  const result = {}
  for (const field of fields) result[field.dataset.key] = plain(field.innerText)
  for (const box of metadata) result[box.dataset.meta] = plain(box.value)
  return result
}
let last = JSON.stringify(values()), timer, active = false, again = false
function status(text, error = false) {
  $('state').textContent = text
  $('state').classList.toggle('problem',error)
}
async function save() {
  clearTimeout(timer)
  if (active) { again = true; return }
  const next = values()
  if (JSON.stringify(next) === last) { status('Saved on this Mac'); return }
  active = true
  status('Saving…')
  try {
    const response = await fetch('/draft',{
      method:'POST',
      headers:{'Content-Type':'application/json','X-Draft-Key':config.token},
      body:JSON.stringify({values:next,revision:config.revision}),keepalive:true
    })
    if (!response.ok) {
      const msg = response.status === 409 ? 'Newer draft found. Copy your edits before reloading.'
        : response.status === 400 || response.status === 413 ? 'Text too long. Shorten it to save.'
        : 'Save failed. Keep this tab open.'
      status(msg,true)
      return
    }
    config.revision = await response.text()
    last = JSON.stringify(next)
    status('Saved on this Mac')
  } catch { status('Offline. Keep this tab open and try saving again.',true) }
  finally {
    active = false
    if (again) { again = false; save() }
  }
}
function changed() {
  status('Unsaved edits')
  clearTimeout(timer)
  timer = setTimeout(save,550)
}
for (const node of fields.concat(metadata)) {
  node.addEventListener('input',changed)
  node.addEventListener('blur',save)
  node.addEventListener('keydown',e => {
    if (e.key === 'Enter' && !e.isComposing) { e.preventDefault(); node.blur() }
  })
}
document.addEventListener('click',e => {
  if (e.target.closest('a') && document.body.classList.contains('writing')) e.preventDefault()
})
document.addEventListener('keydown',e => {
  if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 's') {e.preventDefault();save()}
})
window.addEventListener('beforeunload',e => {
  if (active || JSON.stringify(values()) !== last) {e.preventDefault();e.returnValue=''}
})
$('save').onclick = save
$('meta').onclick = () => $('details').showModal()
$('done').onclick = () => { $('details').close(); save() }
$('preview').onclick = () => {
  save()
  const editing = document.body.classList.toggle('writing')
  for (const field of fields) field.setAttribute('contenteditable',editing?'plaintext-only':'false')
  $('preview').textContent = editing ? 'Preview' : 'Edit copy'
}
