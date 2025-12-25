
export const SHAPE_TEMPLATES: Record<string, { shape_data: any, connection_rules: any }> = {
    "elbow": {
        "shape_data": {
            "commands": [
                {
                    "d": "M -20 -25 L -14 -25 L -14 -14 A 14 14 0 0 1 0 0 L 25 0 L 25 20 L -20 20 Z",
                    "x": 0,
                    "y": 0,
                    "fill": "#CCCCCC",
                    "type": "path"
                },
                {
                    "d": "M -11 -25 L -11 -11 A 11 11 0 0 1 0 0 L 25 0",
                    "x": 0,
                    "y": 0,
                    "type": "path",
                    "stroke": "#666666"
                },
                {
                    "x1": -20,
                    "x2": -11,
                    "y1": -25,
                    "y2": -25,
                    "type": "line"
                },
                {
                    "x1": 25,
                    "x2": 25,
                    "y1": 0,
                    "y2": 9,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female",
                    "position": [
                        -0.5,
                        -0.83
                    ],
                    "direction": [
                        0,
                        -1
                    ]
                },
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female",
                    "position": [
                        0.83,
                        0.5
                    ],
                    "direction": [
                        1,
                        0
                    ]
                }
            ]
        }
    },
    "socket": {
        "shape_data": {
            "commands": [
                {
                    "h": 16,
                    "w": 40,
                    "x": -20,
                    "y": -8,
                    "type": "rect"
                },
                {
                    "x1": -15,
                    "x2": -15,
                    "y1": -8,
                    "y2": 8,
                    "type": "line"
                },
                {
                    "x1": 15,
                    "x2": 15,
                    "y1": -8,
                    "y2": 8,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female"
                }
            ]
        }
    },
    "bucket": { // Alias for Socket usually, but let's stick to what we fetched
        // ... actually I got 'socket' above.
        "shape_data": { "commands": [] }, "connection_rules": { "ports": [] }
    },
    "pipe": {
        "shape_data": {
            "commands": [
                {
                    "h": 10,
                    "w": 100,
                    "x": -50,
                    "y": -5,
                    "type": "rect"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "Start",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                },
                {
                    "name": "End",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                }
            ]
        }
    },
    "tee": {
        "shape_data": {
            "commands": [
                {
                    "d": "M -35 -14 L 35 -14 L 35 14 L 14 14 L 14 30 L -14 30 L -14 14 L -35 14 Z",
                    "x": 0,
                    "y": 0,
                    "fill": "#CCCCCC",
                    "type": "path"
                },
                {
                    "x1": -28,
                    "x2": -28,
                    "y1": -14,
                    "y2": 14,
                    "type": "line"
                },
                {
                    "x1": 28,
                    "x2": 28,
                    "y1": -14,
                    "y2": 14,
                    "type": "line"
                },
                {
                    "x1": -14,
                    "x2": 14,
                    "y1": 21,
                    "y2": 21,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female",
                    "position": [
                        -1,
                        0
                    ],
                    "direction": [
                        -1,
                        0
                    ]
                },
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female",
                    "position": [
                        1,
                        0
                    ],
                    "direction": [
                        1,
                        0
                    ]
                },
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female",
                    "position": [
                        0,
                        1
                    ],
                    "direction": [
                        0,
                        1
                    ]
                }
            ]
        }
    },
    "cap": {
        "shape_data": {
            "commands": [
                {
                    "h": 20,
                    "w": 15,
                    "x": -7.5,
                    "y": -10,
                    "type": "rect"
                },
                {
                    "x1": 0,
                    "x2": 0,
                    "y1": -10,
                    "y2": 10,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female"
                }
            ]
        }
    },
    "valve": {
        "shape_data": {
            "commands": [
                {
                    "r": 10,
                    "x": 0,
                    "y": 0,
                    "type": "circle"
                },
                {
                    "x1": -20,
                    "x2": -10,
                    "y1": 0,
                    "y2": 0,
                    "type": "line"
                },
                {
                    "x1": 10,
                    "x2": 20,
                    "y1": 0,
                    "y2": 0,
                    "type": "line"
                },
                {
                    "x1": -5,
                    "x2": 5,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                },
                {
                    "x1": -5,
                    "x2": 5,
                    "y1": 5,
                    "y2": -5,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male",
                    "position": [
                        -0.5,
                        0
                    ],
                    "direction": [
                        -1,
                        0
                    ]
                },
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male",
                    "position": [
                        0.5,
                        0
                    ],
                    "direction": [
                        1,
                        0
                    ]
                }
            ]
        }
    },
    "stop_valve": {
        "shape_data": {
            "commands": [
                {
                    "r": 10,
                    "x": 0,
                    "y": 0,
                    "type": "circle"
                },
                {
                    "x1": -20,
                    "x2": -10,
                    "y1": 0,
                    "y2": 0,
                    "type": "line"
                },
                {
                    "x1": 10,
                    "x2": 20,
                    "y1": 0,
                    "y2": 0,
                    "type": "line"
                },
                {
                    "x1": -5,
                    "x2": 5,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                },
                {
                    "x1": -5,
                    "x2": 5,
                    "y1": 5,
                    "y2": -5,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male",
                    "position": [
                        -1,
                        0
                    ],
                    "direction": [
                        -1,
                        0
                    ]
                },
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male",
                    "position": [
                        1,
                        0
                    ],
                    "direction": [
                        1,
                        0
                    ]
                }
            ]
        }
    },
    "reducing_socket": {
        "shape_data": {
            "commands": [
                {
                    "h": 16,
                    "w": 40,
                    "x": -20,
                    "y": -8,
                    "type": "rect"
                },
                {
                    "x1": -15,
                    "x2": -15,
                    "y1": -8,
                    "y2": 8,
                    "type": "line"
                },
                {
                    "x1": 15,
                    "x2": 15,
                    "y1": -8,
                    "y2": 8,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "female",
                    "gender": "female"
                }
            ]
        }
    },
    "eras_male": {
        "shape_data": {
            "commands": [
                {
                    "h": 12,
                    "w": 14,
                    "x": -20,
                    "y": -6,
                    "type": "rect"
                },
                {
                    "h": 18,
                    "w": 10,
                    "x": -6,
                    "y": -9,
                    "type": "rect"
                },
                {
                    "d": "M4,-6 L16,-5 L16,5 L4,6 Z",
                    "type": "path"
                },
                {
                    "x1": 6,
                    "x2": 8,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                },
                {
                    "x1": 9,
                    "x2": 11,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                },
                {
                    "x1": 12,
                    "x2": 14,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                },
                {
                    "x1": 15,
                    "x2": 17,
                    "y1": -5,
                    "y2": 5,
                    "type": "line"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "r",
                    "gender": "male"
                }
            ]
        }
    },
    "eras_female": {
        "shape_data": {
            "commands": [
                {
                    "h": 12,
                    "w": 14,
                    "x": -20,
                    "y": -6,
                    "type": "rect"
                },
                {
                    "h": 18,
                    "w": 10,
                    "x": -6,
                    "y": -9,
                    "type": "rect"
                },
                {
                    "h": 14,
                    "w": 12,
                    "x": 4,
                    "y": -7,
                    "type": "rect"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "gfemale",
                    "gender": "female"
                }
            ]
        }
    },
    "eras_meter": {
        "shape_data": {
            "commands": [
                {
                    "h": 12,
                    "w": 14,
                    "x": -20,
                    "y": -6,
                    "type": "rect"
                },
                {
                    "h": 18,
                    "w": 10,
                    "x": -6,
                    "y": -9,
                    "type": "rect"
                },
                {
                    "h": 8,
                    "w": 6,
                    "x": 4,
                    "y": -4,
                    "type": "rect"
                },
                {
                    "h": 14,
                    "w": 12,
                    "x": 10,
                    "y": -7,
                    "type": "rect"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "gfemale",
                    "gender": "female"
                }
            ]
        }
    },
    "shimoku": {
        "shape_data": {
            "commands": [
                {
                    "h": 12,
                    "w": 14,
                    "x": -20,
                    "y": -6,
                    "type": "rect"
                },
                {
                    "h": 14,
                    "w": 12,
                    "x": -6,
                    "y": -7,
                    "type": "rect"
                }
            ]
        },
        "connection_rules": {
            "ports": [
                {
                    "name": "",
                    "size": "",
                    "type": "male",
                    "gender": "male"
                },
                {
                    "name": "",
                    "size": "",
                    "type": "gfemale",
                    "gender": "female"
                }
            ]
        }
    }
};
