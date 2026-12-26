"""Works out the numbers in FigureEstimator.swift from the US Army's ANSUR II
survey (2012), cleared for unlimited public release. The survey files are not
kept in this repository; they come from
https://tools.openlab.psu.edu/publicData/ANSUR_II_MALE_Public.csv and ..._FEMALE_...

    python3 -I fit_ansur.py <folder with both files>

For each sex and part, the least-squares fit of
    cm = a + b * height in cm + c * weight in kg
and the spread that is left over (one standard deviation).
"""
import csv, os, sys

PARTS = [('neck', 'neckcircumference'), ('shoulders', 'shouldercircumference'), ('chest', 'chestcircumference'),
         ('waist', 'waistcircumference'), ('hips', 'buttockcircumference'), ('arm', 'bicepscircumferenceflexed'),
         ('forearm', 'forearmcircumferenceflexed'), ('thigh', 'thighcircumference'), ('calf', 'calfcircumference')]

def solve(m):
    n = len(m)
    for i in range(n):
        j = max(range(i, n), key=lambda j: abs(m[j][i])); m[i], m[j] = m[j], m[i]
        for r in range(n):
            if r != i: f = m[r][i]/m[i][i]; m[r] = [x-f*y for x, y in zip(m[r], m[i])]
    return [m[i][n]/m[i][i] for i in range(n)]

for sex in ('male', 'female'):
    with open(os.path.join(sys.argv[1], 'ANSUR_II_%s_Public.csv' % sex.upper()), encoding='latin-1') as f: rows = list(csv.DictReader(f))
    people = [(1.0, float(r['stature'])/10, float(r['weightkg'])/10) for r in rows]    # the survey is in mm and tenths of a kg
    mean = [sum(p[k] for p in people)/len(people) for k in (1, 2)]
    print('// %s: %d people, average %.1f cm and %.1f kg, %.0f-%.0f kg' % (sex, len(people), *mean, min(p[2] for p in people), max(p[2] for p in people)))
    for part, column in PARTS:
        y = [float(r[column])/10 for r in rows]
        a, b, c = solve([[sum(p[i]*p[j] for p in people) for j in range(3)] + [sum(p[i]*v for p, v in zip(people, y))] for i in range(3)])
        spread = (sum((v-a-b*p[1]-c*p[2])**2 for p, v in zip(people, y))/(len(y)-3))**.5
        print('.%s: .init(%.3f, %.5f, %.5f, spread: %.2f),' % (part, a, b, c, spread) + '    // average %.1f' % (sum(y)/len(y)))
