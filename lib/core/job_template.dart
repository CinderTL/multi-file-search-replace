const replacementJobLlmTemplate = '''
You are producing a replacement job file for Multi-File Search.

Output ONLY valid JSON. No markdown fences. No commentary.

Schema:
{
  "version": 1,
  "replacements": [
    {
      "find": "<current text as it appears in the files>",
      "replace": "<corrected text>",
      "exact": true
    }
  ]
}

Rules:
- One object per find string. Never put multiple terms in "find".
- If Scarlet Gold, Crimson, and Red Gold should all become Red Gold, emit three objects.
- "find" is the wrong/current text. "replace" is what it should become.
- Copy punctuation, spaces, and capitalization exactly.
- "exact": true means the find text must not sit inside a longer word. Example: "Class: Medic" must not match "Class: Medical Apprentice". Use true unless substring matching is required.
- Do not put chapter numbers, notes, comments, or explanations in find or replace.
- Skip a row when find and replace are identical, unless the change is capitalization only.
- Extra keys are ignored. Missing "exact" defaults to true.

CSV alternative (same meaning):
find,replace,exact
"Class: Medic","Class: Medical Apprentice",true
"Gao Qing","Gao Chen",true
''';
