import { describe, expect, it } from 'vitest'
import { getLinuxTunHint } from './linuxTun'

describe('Linux TUN diagnostics', () => {
  const error = 'Start TUN listening error: configure tun interface: no such device'
  const kernel = '7.2.15-arch1-1'
  const check = (files: string[], line = error): ReturnType<typeof getLinuxTunHint> =>
    getLinuxTunHint(line, kernel, (path) => files.includes(path))

  it('suggests a reboot only when both the running driver and module tree are missing', () => {
    expect(check(['/dev/net/tun'])).toBe('tun.error.kernelUpdated')
    expect(check([`/usr/lib/modules/${kernel}/kernel`])).toBe('tun.error.missingDevice')
    expect(check(['/sys/class/misc/tun'])).toBe('tun.error.missingDevice')
    expect(check(['/sys/class/misc/tun', '/dev/net/tun'])).toBeUndefined()
  })

  it('distinguishes permissions and unrelated failures from upgrades', () => {
    expect(check([], 'configure tun interface: operation not permitted')).toBe(
      'tun.error.linuxPermission'
    )
    expect(check([], 'open /dev/net/tun: permission denied')).toBe('tun.error.linuxPermission')
    expect(check([], 'open /dev/net/tun: no such file or directory')).toBe(
      'tun.error.kernelUpdated'
    )
    expect(check([], 'route via eth0: no such device')).toBeUndefined()
    expect(check([], 'configure tun interface: device or resource busy')).toBeUndefined()
  })
})
