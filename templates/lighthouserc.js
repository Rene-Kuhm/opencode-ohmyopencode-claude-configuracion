module.exports = {
	ci: {
		collect: {
			startServerCommand: "npm run start",
			startServerReadyPattern: "started server on",
			startServerReadyTimeout: 30000,
			url: [
				"http://localhost:3000",
				"http://localhost:3000/about",
				"http://localhost:3000/blog",
			],
			numberOfRuns: 3,
			settings: {
				preset: "desktop",
				throttling: {
					rttMs: 40,
					throughputKbps: 10240,
					cpuSlowdownMultiplier: 1,
				},
				screenEmulation: {
					mobile: false,
					width: 1350,
					height: 940,
					deviceScaleFactor: 1,
					disabled: false,
				},
			},
		},
		assert: {
			preset: "lighthouse:recommended",
			assertions: {
				"categories:performance": ["error", { minScore: 0.9 }],
				"categories:accessibility": ["error", { minScore: 0.9 }],
				"categories:best-practices": ["error", { minScore: 0.9 }],
				"categories:seo": ["error", { minScore: 0.9 }],

				"first-contentful-paint": ["error", { maxNumericValue: 2000 }],
				"largest-contentful-paint": ["error", { maxNumericValue: 2500 }],
				"cumulative-layout-shift": ["error", { maxNumericValue: 0.1 }],
				"total-blocking-time": ["error", { maxNumericValue: 300 }],
				"speed-index": ["error", { maxNumericValue: 3000 }],

				interactive: ["error", { maxNumericValue: 3500 }],
				"max-potential-fid": ["error", { maxNumericValue: 130 }],

				"uses-responsive-images": "warn",
				"uses-optimized-images": "warn",
				"modern-image-formats": "warn",
				"uses-text-compression": "error",
				"uses-rel-preconnect": "warn",

				"font-display": "warn",
				"unminified-css": "error",
				"unminified-javascript": "error",
				"unused-css-rules": "warn",

				"dom-size": ["warn", { maxNumericValue: 1500 }],
				"bootup-time": ["warn", { maxNumericValue: 3500 }],
				"mainthread-work-breakdown": ["warn", { maxNumericValue: 4000 }],

				redirects: "error",
				"uses-http2": "error",
				"efficient-animated-content": "warn",

				"aria-valid-attr": "error",
				"color-contrast": "error",
				"image-alt": "error",
				label: "error",
				"link-name": "error",
				"meta-viewport": "error",

				canonical: "error",
				"meta-description": "error",
				"document-title": "error",
				hreflang: "warn",
				"robots-txt": "warn",
			},
		},
		upload: {
			target: "temporary-public-storage",
			reportFilenamePattern:
				"lighthouse-%%PATHNAME%%-%%DATETIME%%.report.%%EXTENSION%%",
		},
	},
};
