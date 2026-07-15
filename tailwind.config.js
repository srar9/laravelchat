/** @type {import('tailwindcss').Config} */
export default {
    content: [
        './resources/**/*.blade.php',
        './resources/**/*.js',
        './resources/**/*.vue',
        './app/**/*.php',
    ],
    theme: {
        extend: {
            fontFamily: {
                sans: [
                    '-apple-system',
                    'BlinkMacSystemFont',
                    '"SF Pro Display"',
                    '"SF Pro Text"',
                    '"Inter"',
                    '"Segoe UI"',
                    'system-ui',
                    'sans-serif',
                ],
                display: [
                    '"SF Pro Display"',
                    '-apple-system',
                    'BlinkMacSystemFont',
                    '"Inter"',
                    'sans-serif',
                ],
                mono: ['"SF Mono"', 'ui-monospace', 'SFMono-Regular', 'Menlo', 'monospace'],
            },
            colors: {
                // Apple system colors (light)
                app: {
                    bg: '#FFFFFF',
                    bg_secondary: '#F5F5F7',
                    bg_tertiary: '#ECECEE',
                    card: '#FFFFFF',
                    separator: '#E5E5EA',
                    text: '#1D1D1F',
                    text_secondary: '#6E6E73',
                    text_tertiary: '#AEAEB2',
                    accent: '#0A84FF',
                    accent_hover: '#0066CC',
                    green: '#30D158',
                    red: '#FF3B30',
                    orange: '#FF9500',
                    yellow: '#FFCC00',
                    purple: '#AF52DE',
                    pink: '#FF2D55',
                },
                'dark-app': {
                    bg: '#000000',
                    bg_secondary: '#1C1C1E',
                    bg_tertiary: '#2C2C2E',
                    card: '#1C1C1E',
                    separator: '#38383A',
                    text: '#FFFFFF',
                    text_secondary: '#98989D',
                    text_tertiary: '#636366',
                },
            },
            fontSize: {
                'caption': ['12px', '16px'],
                'body': ['17px', '22px'],
                'headline': ['22px', '28px'],
                'title': ['28px', '34px'],
            },
            borderRadius: {
                'xl': '12px',
                '2xl': '16px',
                '3xl': '20px',
                '4xl': '28px',
            },
            boxShadow: {
                'apple': '0 1px 3px rgba(0,0,0,0.04), 0 4px 12px rgba(0,0,0,0.04)',
                'apple-hover': '0 2px 6px rgba(0,0,0,0.06), 0 8px 24px rgba(0,0,0,0.08)',
                'bubble-out': '0 1px 2px rgba(10, 132, 255, 0.25)',
            },
            transitionTimingFunction: {
                'apple': 'cubic-bezier(0.25, 0.46, 0.45, 0.94)',
            },
            animation: {
                'fade-in': 'fadeIn 0.25s ease-out',
                'slide-up': 'slideUp 0.3s cubic-bezier(0.25, 0.46, 0.45, 0.94)',
                'slide-in-right': 'slideInRight 0.3s cubic-bezier(0.25, 0.46, 0.45, 0.94)',
                'bubble-in': 'bubbleIn 0.2s ease-out',
                'shimmer': 'shimmer 1.5s infinite',
            },
            keyframes: {
                fadeIn: {
                    '0%': { opacity: '0' },
                    '100%': { opacity: '1' },
                },
                slideUp: {
                    '0%': { opacity: '0', transform: 'translateY(8px)' },
                    '100%': { opacity: '1', transform: 'translateY(0)' },
                },
                slideInRight: {
                    '0%': { opacity: '0', transform: 'translateX(12px)' },
                    '100%': { opacity: '1', transform: 'translateX(0)' },
                },
                bubbleIn: {
                    '0%': { opacity: '0', transform: 'scale(0.85)' },
                    '100%': { opacity: '1', transform: 'scale(1)' },
                },
                shimmer: {
                    '0%': { backgroundPosition: '-200% 0' },
                    '100%': { backgroundPosition: '200% 0' },
                },
            },
        },
    },
    plugins: [
        require('@tailwindcss/forms'),
        require('@tailwindcss/typography'),
    ],
};
