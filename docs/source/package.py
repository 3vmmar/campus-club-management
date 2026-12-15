"""Builds the submission zips in submission/ (without app/.env, build output and report sources)."""
import os, shutil, zipfile
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SKIP_DIRS = {'node_modules', 'bin', 'obj', 'source', 'submission'}
PACKS = {
    'CSAI202_F26_T0001_ProjectPhase1': ['README.md', 'CampusClub.slnx', 'app', 'tests', 'database/mysql', 'database/backup', 'database/setup_database.ps1',
                                        'docs/CSAI202_F26_T0001_ProjectPhase1.pdf', 'docs/screenshots'],
    'CSAI202_F26_T0001_ProjectPhase2': ['README.md', 'CampusClub.slnx', 'app', 'tests', 'database', 'docs/CSAI202_F26_T0001_ProjectPhase2.pdf',
                                        'docs/CSAI202_F26_T0001_ProjectPhase1.pdf', 'docs/CSAI202_F26_T0001_DemoVideo.mp4',
                                        'docs/demo_video_script.md', 'docs/screenshots'],
}
os.makedirs(os.path.join(ROOT, 'submission'), exist_ok=True)
for name, items in PACKS.items():
    out = os.path.join(ROOT, 'submission', name + '.zip')
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for item in items:
            base = os.path.join(ROOT, item)
            paths = [base] if os.path.isfile(base) else [
                os.path.join(d, f) for d, dirs, files in os.walk(base)
                if not dirs.__setitem__(slice(None), [x for x in dirs if x not in SKIP_DIRS]) for f in files if f != '.env']
            for p in paths:
                z.write(p, name + '/' + os.path.relpath(p, ROOT).replace(os.sep, '/'))
    with zipfile.ZipFile(out) as z:
        bad = [n for n in z.namelist() if n.endswith('/.env') or any(x in n for x in ('node_modules', '/bin/', '/obj/'))]
        print(name, len(z.namelist()), 'files', 'PROBLEM: ' + str(bad) if bad else 'clean')
    shutil.copy(os.path.join(ROOT, 'docs', name + '.pdf'), os.path.join(ROOT, 'submission'))
shutil.copy(os.path.join(ROOT, 'docs', 'CSAI202_F26_T0001_DemoVideo.mp4'), os.path.join(ROOT, 'submission'))

# ---- one zip with everything: reports and video at the top, project files in folders
FINAL = 'CSAI202_F26_T0001_FinalSubmission'
out = os.path.join(ROOT, 'submission', FINAL + '.zip')
top_files = ['docs/CSAI202_F26_T0001_ProjectPhase1.pdf', 'docs/CSAI202_F26_T0001_ProjectPhase2.pdf',
             'docs/CSAI202_F26_T0001_DemoVideo.mp4', 'README.md']
trees = ['CampusClub.slnx', 'app', 'tests', 'database', 'docs/screenshots', 'docs/demo_video_script.md']
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    for f in top_files:
        if f == 'README.md':
            text = open(os.path.join(ROOT, f), encoding='utf-8').read()
            row = '| `docs/` | Reports, screenshots, the demo video (`CSAI202_F26_T0001_DemoVideo.mp4`) and its timeline |'
            assert row in text
            text = text.replace(row, '\n'.join([
                '| `CSAI202_F26_T0001_ProjectPhase1.pdf` | Project Phase 1 report: every application screen and its functionality |',
                '| `CSAI202_F26_T0001_ProjectPhase2.pdf` | Final report: analysis, design, implementation and workload distribution |',
                '| `CSAI202_F26_T0001_DemoVideo.mp4` | Demo video (3 min 20 s) |',
                '| `docs/` | Screenshots of every screen and the demo video timeline |']))
            z.writestr(FINAL + '/README.md', text)
        else:
            z.write(os.path.join(ROOT, f), FINAL + '/' + os.path.basename(f))
    for item in trees:
        base = os.path.join(ROOT, item)
        paths = [base] if os.path.isfile(base) else [
            os.path.join(d, f) for d, dirs, files in os.walk(base)
            if not dirs.__setitem__(slice(None), [x for x in dirs if x not in SKIP_DIRS]) for f in files if f != '.env']
        for p in paths:
            z.write(p, FINAL + '/' + os.path.relpath(p, ROOT).replace(os.sep, '/'))
with zipfile.ZipFile(out) as z:
    bad = [n for n in z.namelist() if n.endswith('/.env') or any(x in n for x in ('node_modules', '/bin/', '/obj/'))]
    print(FINAL, len(z.namelist()), 'files', 'PROBLEM: ' + str(bad) if bad else 'clean')
