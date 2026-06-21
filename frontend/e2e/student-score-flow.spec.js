import { test, expect } from '@playwright/test'

async function addGrade(page, { studentId, courseLabel, score }) {
  await page.goto('/scores')
  await page.getByRole('tab', { name: '录入成绩' }).click()

  const form = page.locator('.el-form').first()
  await form.locator('.el-input-number input').first().fill(String(studentId))
  await form.locator('.el-select').click()
  await page.getByRole('option', { name: new RegExp(courseLabel) }).click()
  await form.locator('.el-input-number input').nth(1).fill(String(score))
  await page.getByRole('button', { name: '提交成绩' }).click()
  await page.waitForTimeout(500)
}

test.describe('云购商城后台 E2E', () => {
  test('首页与侧边栏导航', async ({ page }) => {
    await page.goto('/home')
    await expect(page.getByText('欢迎使用学生成绩管理系统')).toBeVisible()
    await page.getByRole('menuitem', { name: '学生管理' }).click()
    await expect(page.getByRole('heading', { name: '学生管理' })).toBeVisible()
    await page.getByRole('menuitem', { name: '成绩管理' }).click()
    await expect(page.getByRole('heading', { name: '成绩管理' })).toBeVisible()
    await page.getByRole('menuitem', { name: '成绩图表' }).click()
    await expect(page.getByRole('heading', { name: '成绩图表' })).toBeVisible()
  })

  test('按商品ID查询种子数据', async ({ page }) => {
    await page.goto('/students')
    await page.getByPlaceholder('请输入学号查询').fill('1000')
    await page.getByRole('button', { name: '查询学生' }).click()
    await expect(page.locator('.el-descriptions')).toContainText('1000')
  })

  test('查询不存在商品ID显示空状态', async ({ page }) => {
    await page.goto('/students')
    await page.getByPlaceholder('请输入学号查询').fill('99999')
    await page.getByRole('button', { name: '查询学生' }).click()
    await expect(page.getByText('请输入学号查询，或添加新学生')).toBeVisible()
  })

  test('添加商品上架成功', async ({ page }) => {
    const suffix = Date.now().toString().slice(-6)
    await page.goto('/students')
    await page.getByRole('button', { name: '添加学生' }).click()

    const dialog = page.getByRole('dialog')
    await expect(dialog).toBeVisible()
    await dialog.getByPlaceholder('请输入学生姓名').fill(`E2E商品${suffix}`)
    await dialog.getByPlaceholder('例如：101').fill('201')
    await dialog.getByPlaceholder('请输入手机号').fill(`138${suffix}0000`.slice(0, 11))
    await dialog.getByPlaceholder('请选择出生日期').click()
    await page.locator('.el-date-table-cell__text').filter({ hasText: /^15$/ }).first().click()
    await dialog.getByRole('button', { name: '确定' }).click()

    await expect(page.locator('.el-message').filter({ hasText: '添加成功' })).toBeVisible()
  })

  test('修改商品信息成功', async ({ page }) => {
    await page.goto('/students')
    await page.getByPlaceholder('请输入学号查询').fill('1000')
    await page.getByRole('button', { name: '查询学生' }).click()
    await expect(page.locator('.el-descriptions')).toBeVisible()

    await page.getByRole('button', { name: '修改信息' }).click()
    const dialog = page.getByRole('dialog')
    const phoneInput = dialog.getByPlaceholder('请输入手机号')
    const originalPhone = await phoneInput.inputValue()
    const newPhone = originalPhone === '13800138001' ? '13800138000' : '13800138001'
    await phoneInput.fill(newPhone)
    await dialog.getByRole('button', { name: '确定' }).click()

    await expect(page.locator('.el-message').filter({ hasText: '修改成功' })).toBeVisible()
    await expect(page.locator('.el-descriptions')).toContainText(newPhone)

    await page.getByRole('button', { name: '修改信息' }).click()
    await dialog.getByPlaceholder('请输入手机号').fill(originalPhone)
    await dialog.getByRole('button', { name: '确定' }).click()
    await expect(page.locator('.el-message').filter({ hasText: '修改成功' })).toBeVisible()
  })

  test('按关键词模糊搜索订单', async ({ page }) => {
    await page.goto('/scores')
    await page.getByRole('tab', { name: '按姓名查询' }).click()
    await page.getByPlaceholder('请输入学生姓名（支持模糊查询）').fill('压测')
    await page.getByRole('button', { name: '查询' }).click()

    const panel = page.getByRole('tabpanel', { name: '按姓名查询' })
    await expect(panel.locator('.el-table__body tr').first()).toBeVisible({ timeout: 15_000 })
  })

  test('提交订单并查询订单列表', async ({ page }) => {
    await addGrade(page, { studentId: 1000, courseLabel: '高等数学', score: 90 })

    await page.getByRole('tab', { name: '按学号查询' }).click()
    await page.locator('.toolbar .el-input-number input').fill('1000')
    await page.getByRole('button', { name: '查询' }).click()

    const queryPanel = page.getByRole('tabpanel', { name: '按学号查询' })
    await expect(queryPanel.locator('.el-table__body')).toContainText('90')
    await expect(queryPanel.locator('.el-table__body tr').first()).toBeVisible()
  })

  test('订单录入表单必填校验', async ({ page }) => {
    await page.goto('/scores')
    await page.getByRole('tab', { name: '录入成绩' }).click()
    await page.getByRole('button', { name: '提交成绩' }).click()
    await expect(page.getByText('请输入学号')).toBeVisible()
  })

  test('查询不存在用户的订单为空', async ({ page }) => {
    await page.goto('/scores')
    await page.getByRole('tab', { name: '按学号查询' }).click()
    await page.locator('.toolbar .el-input-number input').fill('99999')
    await page.getByRole('button', { name: '查询' }).click()

    const panel = page.getByRole('tabpanel', { name: '按学号查询' })
    await expect(panel.getByText('暂无成绩数据')).toBeVisible()
  })

  test('生成销售统计柱状图', async ({ page }) => {
    await addGrade(page, { studentId: 1000, courseLabel: '英语', score: 85 })

    await page.goto('/chart')
    await page.locator('.toolbar .el-input-number input').fill('1000')
    await page.getByRole('button', { name: '生成图表' }).click()
    await expect(page.locator('.chart-box')).toBeVisible({ timeout: 15_000 })
    await expect(page.locator('canvas')).toBeVisible()
  })
})
