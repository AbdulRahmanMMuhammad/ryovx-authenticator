# Ryovx Authenticator
# Privacy Policy

Version 1.0

1. Who we are. Ryovx Authenticator ("the App") is owned and developed by AbdulRahman Muhammad Rabie Ahmed, founder and owner of Ryovx ("the Developer"). Contact: WhatsApp, https://wa.me/@MsgRyovx.

2. Summary. The App creates one-time codes on Your device. It has no accounts, no server of its own, no advertising and no analytics. Your accounts and secret keys stay in an encrypted vault on Your device. The Developer does not receive them. The only network use is the optional website icon request described in section 5.

3. Data the App stores on Your device. Accounts that You add (service name, account name, secret key, code settings), tags, custom services and service icons that You create or fetch, Your settings (language, theme, lock mode) and Your acceptance of the current Agreement. This data stays on Your device.

4. Permissions.
- Biometrics: lets Android check Your fingerprint or face when You use device lock. The App never receives Your biometric data.
- Camera: requested only when You choose to scan a QR code. You can refuse it and add accounts by typing or pasting. Camera frames are read in memory to find the code and are not saved or sent.
- Internet: used only to fetch a website icon for a service when You save or refresh a service that has a website domain, and for the automatic icon refresh described in section 5. It is not used for Your accounts, secret keys or codes.

5. Website icons. When You save or refresh a service that has a website domain, the App connects over HTTPS directly to that website, follows at most three redirects within the same site, and requests its icon. The App sends no cookies, account names, secret keys, codes or tags. The request contains only the website name and standard technical headers, including a User-Agent that identifies the App as RyovxAuthenticator. The website sees Your IP address and the requested domain, as with any web request, and Your network and DNS provider can see the domain. Plain HTTP is not used. The App limits the size and time of the download, checks that the file is an image, and stores a reduced PNG encrypted on Your device with the service. Automatic refresh: once per unlocked session, after You unlock the App, it refreshes up to three saved icons that are more than seven days old. This applies only to services whose domain You entered and that already have an icon, and it uses the same request as above. If a refresh fails, the old icon is kept. The App does not fetch icons while locked, in the background or when You import accounts, and never for a service without a domain. If You enter no domain, or the icon cannot be fetched, the App shows a default logo or the first letter of the name. No third-party icon service is used.

6. How data is protected. The vault is encrypted on Your device. In Settings You choose no lock, device lock, or an app password. With no lock, the App opens without a prompt, so anyone who can open it on Your unlocked phone can see Your codes. With an app password, the vault key is derived from Your password with PBKDF2-HMAC-SHA256 (600,000 iterations) and AES-256-GCM is used; the password must have at least 10 characters, and wrong attempts cause increasing delays. The Developer cannot recover a forgotten password and the stored codes cannot then be recovered. The App hides its content from screenshots and the recent-apps view and turns off Android cloud backup of its data. No software is perfectly secure; a lost, rooted or infected device may expose Your codes.

7. Export and transfer. You choose when to export and where the export goes. An export in the format that other authenticator apps read can be used by anyone who gets the file or QR code. A Ryovx protected export is encrypted with a passphrase You choose and also carries Your custom service names, descriptions and icons. The Developer does not receive exports.

8. Sharing. The Developer does not collect, sell or share Your personal data. The App has no advertising or analytics. The website icon request in section 5 is the only data that goes to a third party, and it contains only the domain You entered and the technical details of a web request. Android and Your device maker process data under their own policies for features such as biometrics and the camera.

9. Contacting the Developer. If You contact the Developer on WhatsApp, WhatsApp and Meta process Your message under their own terms and privacy policy, and the Developer sees what You send. Do not send secret keys, codes or passwords.

10. Retention and deletion. Data stays on Your device until You delete the accounts in the App or uninstall it. Uninstalling removes the vault and settings. Exported files and QR codes that You made stay where You saved or showed them; delete them Yourself.

11. Your rights. The Developer holds none of Your data, so You access, correct and delete it inside the App. For a question about this policy or to exercise a right under applicable law, contact the Developer using section 1.

12. Changes. If the way the App handles data changes, the Developer will publish a new version and the App will ask You to accept it.
