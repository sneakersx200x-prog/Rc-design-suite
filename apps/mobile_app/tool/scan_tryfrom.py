import glob, re
bad = []
for f in sorted(glob.glob('lib/**/*.dart', recursive=True)):
    s = open(f, encoding='utf-8', errors='ignore').read()
    for m in re.finditer(r'tryFrom\(', s):
        i = m.end() - 1
        depth = 0
        j = i
        while j < len(s):
            if s[j] == '(':
                depth += 1
            elif s[j] == ')':
                depth -= 1
                if depth == 0:
                    break
            j += 1
        tail = s[j + 1:j + 4].strip()
        if tail.startswith('!'):
            line = s[:m.start()].count('\n') + 1
            bad.append(f + ':' + str(line))
print('\n'.join(bad))
print('total', len(bad))
