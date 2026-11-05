// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// System keyring access via secret-tool (org.freedesktop.secrets — gnome-keyring
// on GNOME, ksecretd on KDE). The session cookie lives here instead of gsettings;
// the auth-cookie key remains only as a migrate-then-clear legacy fallback.

import Gio from 'gi://Gio';

// Keyring attribute pair identifying this app's items
const KEYRING_SERVICE = 'opencodego-usage';
const KEYRING_ATTR_WORKSPACE = 'workspace';

// Decodes GLib's waitpid-encoded spawn status to the child exit code
const exitCodeOf = status => (status & 0xff00) >> 8;

// Runs secret-tool with argv (never a shell string) and resolves {ok, stdout}
function secretTool(args, stdinText) {
    return new Promise(resolve => {
        let proc;
        try {
            proc = Gio.Subprocess.new(['secret-tool', ...args],
                Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_PIPE);
        } catch (e) {
            resolve({ ok: false, stdout: '' });
            return;
        }
        // stdin_text carries the secret for 'store'; null for lookup/clear
        proc.communicate_utf8_async(stdinText || null, null, (obj, res) => {
            let stdout = '';
            try {
                [, stdout] = obj.communicate_utf8_finish(res);
            } catch (e) {}
            const code = obj.get_if_exited() ? exitCodeOf(obj.get_status()) : -1;
            resolve({ ok: code === 0, stdout: (stdout || '').trim() });
        });
    });
}

// Looks up the stored session cookie for a workspace; '' when absent or unavailable
export function lookupCookie(ws) {
    if (!ws) return Promise.resolve('');
    return secretTool(['lookup', 'service', KEYRING_SERVICE, KEYRING_ATTR_WORKSPACE, ws])
        .then(r => (r.ok ? r.stdout : ''));
}

// Stores the session cookie for a workspace; resolves true on success
export function storeCookie(ws, cookie) {
    if (!ws || !cookie) return Promise.resolve(false);
    return secretTool(['store', '--label', 'OpenCode Go session',
        'service', KEYRING_SERVICE, KEYRING_ATTR_WORKSPACE, ws], cookie)
        .then(r => r.ok);
}

// Removes the stored session cookie for a workspace
export function clearCookie(ws) {
    if (!ws) return Promise.resolve(false);
    return secretTool(['clear', 'service', KEYRING_SERVICE, KEYRING_ATTR_WORKSPACE, ws])
        .then(r => r.ok);
}
