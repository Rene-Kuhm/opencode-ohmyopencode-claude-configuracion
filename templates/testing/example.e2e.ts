import { expect, type Page, test } from "@playwright/test";

test.describe("Homepage", () => {
	test.beforeEach(async ({ page }) => {
		await page.goto("/");
	});

	test("should load successfully", async ({ page }) => {
		await expect(page).toHaveTitle(/.*/);
		await expect(page.locator("body")).toBeVisible();
	});

	test("should have working navigation", async ({ page }) => {
		const navLinks = page.locator("nav a");
		const count = await navLinks.count();

		expect(count).toBeGreaterThan(0);

		for (let i = 0; i < count; i++) {
			await expect(navLinks.nth(i)).toBeVisible();
		}
	});

	test("should be responsive", async ({ page }) => {
		await page.setViewportSize({ width: 375, height: 667 });
		await expect(page.locator("body")).toBeVisible();

		await page.setViewportSize({ width: 1920, height: 1080 });
		await expect(page.locator("body")).toBeVisible();
	});
});

test.describe("Authentication Flow", () => {
	test("should navigate to login page", async ({ page }) => {
		await page.goto("/");

		const loginButton = page.getByRole("link", {
			name: /log in|sign in|iniciar sesión/i,
		});
		await loginButton.click();

		await expect(page).toHaveURL(/.*login.*/);
	});

	test("should show validation errors", async ({ page }) => {
		await page.goto("/login");

		const submitButton = page.getByRole("button", {
			name: /log in|sign in|ingresar/i,
		});
		await submitButton.click();

		const errorMessage = page
			.locator('[role="alert"], .error, [data-error]')
			.first();
		await expect(errorMessage).toBeVisible();
	});
});

test.describe("Accessibility", () => {
	test("should have proper heading hierarchy", async ({ page }) => {
		await page.goto("/");

		const h1Count = await page.locator("h1").count();
		expect(h1Count).toBe(1);
	});

	test("should have alt text on images", async ({ page }) => {
		await page.goto("/");

		const images = page.locator("img");
		const count = await images.count();

		for (let i = 0; i < count; i++) {
			const img = images.nth(i);
			const alt = await img.getAttribute("alt");
			expect(alt).toBeTruthy();
		}
	});

	test("should be keyboard navigable", async ({ page }) => {
		await page.goto("/");

		const firstFocusable = page
			.locator('a, button, input, [tabindex="0"]')
			.first();
		await firstFocusable.focus();

		await expect(firstFocusable).toBeFocused();
	});
});

test.describe("Performance", () => {
	test("should load within acceptable time", async ({ page }) => {
		const start = Date.now();

		await page.goto("/", { waitUntil: "load" });

		const loadTime = Date.now() - start;
		expect(loadTime).toBeLessThan(3000);
	});

	test("should have no console errors", async ({ page }) => {
		const errors: string[] = [];

		page.on("console", (msg) => {
			if (msg.type() === "error") {
				errors.push(msg.text());
			}
		});

		await page.goto("/");

		expect(errors).toHaveLength(0);
	});
});

class HomePage {
	constructor(private page: Page) {}

	async goto() {
		await this.page.goto("/");
	}

	async clickLogin() {
		await this.page.getByRole("link", { name: /log in|sign in/i }).click();
	}

	async search(query: string) {
		await this.page.getByPlaceholder(/search/i).fill(query);
		await this.page.getByPlaceholder(/search/i).press("Enter");
	}

	async expectVisible() {
		await expect(this.page).toHaveURL("/");
		await expect(this.page.locator("body")).toBeVisible();
	}
}

test.describe("Page Object Model Example", () => {
	test("should use page object pattern", async ({ page }) => {
		const homePage = new HomePage(page);

		await homePage.goto();
		await homePage.expectVisible();
	});
});
