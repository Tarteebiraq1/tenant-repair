"""Tiny UI driver for the smoke test: taps Flutter widgets by their visible text via uiautomator."""
import re, subprocess, sys, time, xml.etree.ElementTree as ET

def sh(*a):
    return subprocess.run(['adb', *a], capture_output=True, text=True).stdout

def nodes():
    sh('shell', 'uiautomator', 'dump', '/sdcard/ui.xml')
    x = sh('shell', 'cat', '/sdcard/ui.xml')
    try:
        root = ET.fromstring(x[x.index('<?xml'):] if '<?xml' in x else x)
    except Exception:
        return []
    return list(root.iter('node'))

def dismiss_anr(ns):
    if any("isn't responding" in (n.get('text') or '') for n in ns):
        for n in ns:
            if (n.get('text') or '') in ('Wait', 'Close app'):
                b = list(map(int, re.findall(r'\d+', n.get('bounds'))))
                sh('shell', 'input', 'tap', str((b[0] + b[2]) // 2), str((b[1] + b[3]) // 2))
                time.sleep(1.5)
                return True
    return False

def tap(text, tries=6):
    for _ in range(tries):
        ns = nodes()
        if dismiss_anr(ns):
            ns = nodes()
        for n in ns:
            label = (n.get('text') or '') + ' ' + (n.get('content-desc') or '')
            if text in label:
                b = list(map(int, re.findall(r'\d+', n.get('bounds'))))
                sh('shell', 'input', 'tap', str((b[0] + b[2]) // 2), str((b[1] + b[3]) // 2))
                time.sleep(1.6)
                return True
        time.sleep(1.5)
    print('NOT FOUND:', text)
    labels = [((n.get('text') or '') + '|' + (n.get('content-desc') or '')).strip('|') for n in nodes()]
    print('  visible:', [l for l in labels if l][:40])
    return False

def shot(name):
    time.sleep(1.2)
    dismiss_anr(nodes())
    with open(f'shots/{name}.png', 'wb') as f:
        f.write(subprocess.run(['adb', 'exec-out', 'screencap', '-p'], capture_output=True).stdout)

def back():
    sh('shell', 'input', 'keyevent', '4'); time.sleep(1.2)

def scroll():
    sh('shell', 'input', 'swipe', '540', '1700', '540', '700', '400'); time.sleep(1)

PKG = 'iq.tenantrepair.tenant_repair'
def fresh():
    sh('shell', 'pm', 'disable-user', '--user', '0', 'com.google.android.apps.nexuslauncher')
    sh('shell', 'pm', 'clear', PKG)
    sh('shell', 'am', 'start', '-n', f'{PKG}/.MainActivity'); time.sleep(7)

def main():
    import os; os.makedirs('shots', exist_ok=True)
    fresh(); shot('01-onboarding')
    tap('التالي'); shot('02-onboarding-2')
    tap('لديّ حساب'); shot('03-login')
    # wrong password -> error state
    tap('تسجيل الدخول'); shot('04-login-validation')
    tap('مستأجر'); time.sleep(2); shot('05-tenant-home'); scroll(); shot('06-tenant-home-2')
    tap('الطلبات'); shot('07-tenant-requests')
    tap('TR-1048'); shot('08-request-detail'); scroll(); scroll(); shot('09-request-timeline'); back()
    tap('بلاغ') ; time.sleep(1); shot('10-new-request')
    tap('المطبخ'); tap('متابعة'); shot('11-new-request-cat')
    tap('سباكة'); tap('متابعة'); shot('12-new-request-photos'); back(); back(); back()
    tap('حسابي'); shot('13-profile')
    tap('الإعدادات'); tap('English'); shot('14-settings-en'); back(); tap('Home'); shot('15-tenant-home-en')
    # owner
    fresh(); tap('I already have'); tap('Property owner'); time.sleep(2); shot('16-owner-home'); scroll(); shot('17-owner-home-2')
    tap('Requests'); shot('18-owner-inbox')
    tap('TR-1051'); tap('Approve & assign'); shot('19-approve-sheet'); tap('Confirm assignment'); time.sleep(2); shot('20-approved'); back()
    tap('Properties'); shot('21-properties'); tap('Analytics'); shot('22-analytics'); scroll(); shot('23-analytics-2')
    # technician
    fresh(); tap('I already have'); tap('Technician'); time.sleep(2); shot('24-tech-home')
    tap('Jobs'); shot('25-tech-jobs'); tap('TR-1047'); shot('26-job-new'); tap('Accept job'); time.sleep(2); shot('27-job-accepted')
    back(); tap('In progress'); tap('TR-1048'); scroll(); scroll(); shot('28-job-worklog')
    # dark mode
    tap('Profile') or back(); 
    print('done')

if __name__ == '__main__':
    try:
        main()
    except Exception as e:
        print('SCRIPT ERROR', e)
