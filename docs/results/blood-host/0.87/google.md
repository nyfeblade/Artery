# Google desktop layout

A windowless WKWebView opened the public query `Slack` in a fresh nonpersistent store at 1,280 CSS pixels. JavaScript ran in every view. The comparison used the same Google search URL with no injected styles, sign-in, personal cookies, ad-blocking rules or page markup changes.

| Application name suffix | Search control | Desktop results and right panel |
| --- | --- | --- |
| WebKit default | Input, 578 px | Absent |
| `Artery/0.87` | Input, 578 px | Absent |
| `Artery/0.87 Safari/605.1.15` | Text area, 702 px | Present |

The final [browser configuration](../../../../native/window.blood) retained WebKit’s platform and engine fields, identified Artery and appended a desktop compatibility token through [applicationNameForUserAgent](https://developer.apple.com/documentation/webkit/wkwebviewconfiguration/applicationnameforuseragent). A repeat with that configuration yielded the same desktop markers (`#search`, `#rso` and `#rhs`). Both regular and private browsing use this suffix. Other sites may also vary their responses.

Google can change layouts by query, account, region and experiment. The exact TeamBlind result was not reproduced. Text about disabled JavaScript appeared within some results even while the probe ran JavaScript. Google chooses [title links](https://developers.google.com/search/docs/appearance/title-link) and [snippets](https://developers.google.com/search/docs/appearance/snippet). The browser does not rewrite them.
