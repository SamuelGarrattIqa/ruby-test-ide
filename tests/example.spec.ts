import { test, expect, Page } from '@playwright/test';

// The editor is Monaco; its input surface is a textarea with aria-label
// "Document". Suggestions render in Monaco's ".suggest-widget".
async function openEmptyEditor(page: Page) {
  await page.goto('/');
  const input = page.getByRole('textbox', { name: 'Document' });
  await input.waitFor({ state: 'visible', timeout: 20_000 });
  // Monaco's textarea is behind the rendered code layer; click the surface.
  await page.locator('.monaco-editor .view-lines').click();
  // replace the sample buffer with our own
  await page.keyboard.press(process.platform === 'darwin' ? 'Meta+a' : 'Control+a');
  await page.keyboard.press('Delete');
  return input;
}

test('autocomplete: t.st offers String methods via runtime reflection', async ({ page }) => {
  await openEmptyEditor(page);

  await page.keyboard.type("t = 'test'\n");
  await page.keyboard.type('t.st', { delay: 40 });

  const suggest = page.locator('.suggest-widget');
  await expect(suggest).toBeVisible({ timeout: 15_000 });
  await expect(suggest).toContainText('strip', { timeout: 15_000 });
  await expect(suggest).toContainText('start_with?');
});

test('live eval: runtime state panel shows variable classes and values', async ({ page }) => {
  await openEmptyEditor(page);

  await page.keyboard.type("greeting = 'hello'.upcase\ncount = greeting.length");

  const state = page.locator('#state');
  await expect(state).toContainText('greeting', { timeout: 15_000 });
  await expect(state).toContainText('String');
  await expect(state).toContainText('"HELLO"');
  await expect(state).toContainText('Integer');
});

test('diagnostics: syntax error produces a marker', async ({ page }) => {
  await openEmptyEditor(page);

  await page.keyboard.type('if true\nputs 1');

  // Monaco renders markers as squiggles; assert via the marker overlay class.
  await expect(page.locator('.squiggly-error').first()).toBeVisible({ timeout: 15_000 });
});

test('workspace: sidebar lists files and opens them', async ({ page }) => {
  await page.goto('/');
  // The sidebar is a tree now: leaf rows show the basename ("greeter.rb"),
  // with the full relative path on the title attribute — match on that to
  // avoid picking the wrong file if two folders share a basename.
  const greeter = page.locator('#files .file[title="lib/greeter.rb"]');
  await greeter.click();

  await expect(page.locator('#current-file')).toHaveText('lib/greeter.rb');
  await expect(page.locator('.monaco-editor')).toContainText('class Greeter', { timeout: 15_000 });
});

test('workspace: cross-file completion — greeter. offers methods from lib/greeter.rb', async ({ page }) => {
  await page.goto('/');
  await page.locator('#files .file', { hasText: 'main.rb' }).click();
  await page.locator('.monaco-editor .view-lines').click();

  await page.keyboard.press(process.platform === 'darwin' ? 'Meta+ArrowDown' : 'Control+End');
  await page.keyboard.press('End');
  await page.keyboard.press('Enter');
  await page.keyboard.type('greeter.gre', { delay: 40 });

  const suggest = page.locator('.suggest-widget');
  await expect(suggest).toBeVisible({ timeout: 15_000 });
  await expect(suggest).toContainText('greet', { timeout: 15_000 });
});

test('learn from tests: runs the suite and reports observed methods', async ({ page }) => {
  await page.goto('/');
  await page.locator('#files .file', { hasText: 'main.rb' }).waitFor({ timeout: 15_000 });

  await page.locator('#learn').click();
  await expect(page.locator('#status')).toContainText('methods observed', { timeout: 60_000 });
  await expect(page.locator('#tests-out')).toContainText('learned types for');
  await expect(page.locator('#tests-out')).toContainText('weather_test.rb');
});

test('go to definition: F12 on a method jumps to its file', async ({ page }) => {
  await page.goto('/');
  await page.locator('#files .file', { hasText: 'main.rb' }).click();
  await page.waitForFunction(() => (window as any).__editor?.getModel());

  // put the cursor inside the `greet` call (after the dot) and hit F12
  await page.evaluate(() => {
    const ed = (window as any).__editor;
    const match = ed.getModel().findMatches('greeter.greet', false, false, true, null, false)[0];
    ed.setPosition({
      lineNumber: match.range.startLineNumber,
      column: match.range.startColumn + 'greeter.'.length + 1,
    });
    ed.focus();
  });
  await page.keyboard.press('F12');

  await expect(page.locator('#current-file')).toHaveText('lib/greeter.rb', { timeout: 20_000 });
});

test('workspace: create, edit and save a file with Cmd+S', async ({ page }) => {
  await page.goto('/');
  await page.locator('#files .file', { hasText: 'main.rb' }).waitFor({ timeout: 15_000 });

  page.once('dialog', d => d.accept('scratch_e2e.rb'));
  await page.locator('#new-file').click();
  await expect(page.locator('#current-file')).toHaveText('scratch_e2e.rb', { timeout: 15_000 });

  await page.locator('.monaco-editor .view-lines').click();
  await page.keyboard.type(`stamp = ${Date.now()}`);
  await expect(page.locator('#current-file')).toHaveClass(/dirty/);

  await page.keyboard.press(process.platform === 'darwin' ? 'Meta+s' : 'Control+s');
  await expect(page.locator('#status')).toContainText('saved scratch_e2e.rb', { timeout: 15_000 });
  await expect(page.locator('#current-file')).not.toHaveClass(/dirty/);

  // the saved content must be on disk, readable through the API
  const saved = await page.evaluate(async () => {
    const r = await fetch('/api/file?path=scratch_e2e.rb');
    return (await r.json()).content;
  });
  expect(saved).toContain('stamp = ');
});
