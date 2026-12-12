import { existsSync } from 'fs'
import { release } from 'os'

export function getLinuxTunHint(
  line: string,
  kernel = release(),
  exists: (path: string) => boolean = existsSync
): 'tun.error.kernelUpdated' | 'tun.error.missingDevice' | 'tun.error.linuxPermission' | undefined {
  if (/operation not permitted|permission denied/i.test(line)) return 'tun.error.linuxPermission'
  if (!/(configure tun interface|\/dev\/net\/tun).*no such (device|file)/i.test(line)) {
    return undefined
  }
  // A loaded or built-in driver still works after pacman removes the old module tree.
  if (exists('/sys/class/misc/tun'))
    return exists('/dev/net/tun') ? undefined : 'tun.error.missingDevice'
  return exists(`/usr/lib/modules/${kernel}/kernel`)
    ? 'tun.error.missingDevice'
    : 'tun.error.kernelUpdated'
}
