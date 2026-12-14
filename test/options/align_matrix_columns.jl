module AlignMatrixColumnsTests

using JuliaFormatter: DefaultStyle, YASStyle, BlueStyle, SciMLStyle, MinimalStyle, format_text
using JuliaFormatter.Internal: test_format
using Test

# Format with `align_matrix_columns = true` and check that
#   - the output is `expected`,
#   - formatting the output again does not change it,
#   - the output parses to the same expressions as the input.
function test_align(input, expected, style = DefaultStyle(); options...)
    out = format_text(input, style; align_matrix_columns = true, options...)
    @test out == expected
    @test format_text(out, style; align_matrix_columns = true, options...) == out
    @test Base.remove_linenums!(Meta.parseall(out)) ==
          Base.remove_linenums!(Meta.parseall(input))
end

@testset "align_matrix_columns" begin
    @testset "disabled by default" begin
        str_ = """
        a = [
            100   300 400
            1 eee    40000
        ]
        """
        str = """
        a = [
            100 300 400
            1 eee 40000
        ]
        """
        test_format(str_, str)
        test_format(str_, str; align_matrix_columns = false)
    end

    @testset "elements containing spaces" begin
        str_ = """
        𝚫 = Symmetric([
            a^2 + 2b*c 2a*b 2a*c
            0 b^2 a^2 + 2b*c
            0 0 c^2
        ])
        """
        str = """
        𝚫 = Symmetric([
            a^2 + 2b*c  2a*b  2a*c
            0           b^2   a^2 + 2b*c
            0           0     c^2
        ])
        """
        test_align(str_, str)
        test_align(str, str)

        # extra whitespace in the source is normalised
        str_ = """
        𝚫 = Symmetric([
          a^2 + 2b*c      2a*b 2a*c
               0  b^2   a^2 + 2b*c
            0 0                   c^2
        ])
        """
        test_align(str_, str)
    end

    @testset "unicode identifiers" begin
        str_ = """
        𝐇₀ = [
            ω₁ + δ g 0
            conj(g) ω₂ - b̄ κ
            0 conj(κ) ω₃
        ]
        """
        # b̄ is `b` followed by a combining overbar: it has a display width of 1
        str = """
        𝐇₀ = [
            ω₁ + δ   g        0
            conj(g)  ω₂ - b̄   κ
            0        conj(κ)  ω₃
        ]
        """
        test_align(str_, str)

        str_ = """
        M = [
            𝐇₀ 𝚫 x
            a 𝐇₀𝐇₀ 𝚫
        ]
        """
        str = """
        M = [
            𝐇₀  𝚫     x
            a   𝐇₀𝐇₀  𝚫
        ]
        """
        test_align(str_, str)
    end

    @testset "typed matrices" begin
        str_ = """
        A = Float64[1 22 3
            444 5 66]
        """
        str = """
        A = Float64[
            1    22  3
            444  5   66
        ]
        """
        test_align(str_, str)

        str_ = """
        A = Vector{Int}[
            [1, 2] [3]
            [4] [5, 6, 7]
        ]
        """
        str = """
        A = Vector{Int}[
            [1, 2]  [3]
            [4]     [5, 6, 7]
        ]
        """
        test_align(str_, str)
    end

    @testset "negative elements" begin
        str_ = """
        A = Float64[
            1 -2
            -30 4
            x -y
        ]
        """
        str = """
        A = Float64[
            1    -2
            -30  4
            x    -y
        ]
        """
        test_align(str_, str)
        @test eval(Meta.parse("let x = 5, y = 6; $(strip(str)) end")) ==
              Float64[1 -2; -30 4; 5 -6]

        # `1 - 2` is one element, `1 -2` is two
        str_ = """
        A = [
            1 - 2 3
            10 -2
        ]
        """
        str = """
        A = [
            1 - 2  3
            10     -2
        ]
        """
        test_align(str_, str)
    end

    @testset "nested in other code" begin
        str_ = """
        function f(x)
            if x
                M = T[
                1 22
                333 4
                ]
            end
            return g([
                    a b
                    cc d
                ], x)
        end
        """
        # (the call arguments are nested by the formatter as usual)
        str = """
        function f(x)
            if x
                M = T[
                    1    22
                    333  4
                ]
            end
            return g(
                [
                    a   b
                    cc  d
                ],
                x,
            )
        end
        """
        test_align(str_, str)

        # matrix inside a matrix
        str_ = """
        G = [
            [1 22
             333 4] 5
            6 7
        ]
        """
        str = """
        G = [
            [
                1    22
                333  4
            ] 5
            6 7
        ]
        """
        test_align(str_, str)
    end

    @testset "elements are never nested" begin
        str_ = """
        A = [
            f(aaaaaaaaaa, bbbbbbbbbb) c
            d g(eeeeeeeeee, ffffffffff)
        ]
        """
        str = """
        A = [
            f(aaaaaaaaaa, bbbbbbbbbb)  c
            d                          g(eeeeeeeeee, ffffffffff)
        ]
        """
        test_align(str_, str; margin = 20)
    end

    @testset "comments" begin
        for str in (
            """
            A = [
                1 2
                # comment
                333 4
            ]
            """,
            """
            A = [
                1 2 # comment
                333 4
            ]
            """,
            """
            A = [
                1 2
                333 4 # comment
            ]
            """,
            """
            A = [
                1 #= comment =# 2
                333 4
            ]
            """,
        )
            test_align(str, str)
        end
    end

    @testset "semicolons" begin
        for str in (
            """
            A = [
                1 2;
                333 4
            ]
            """,
            """
            A = [
                1 2;
                333 4;
            ]
            """,
        )
            test_align(str, str)
        end

        # several rows per line: the formatter splits them, but they are not aligned
        str_ = """
        A = [
            1 2; 5 6
            333 4; 7 8
        ]
        """
        str = """
        A = [
            1 2;
            5 6
            333 4;
            7 8
        ]
        """
        test_align(str_, str)
    end

    @testset "unequal rows" begin
        for str in (
            """
            A = [
                1 2
                333 4 5
            ]
            """,
            """
            A = [
                1 2
                333
            ]
            """,
        )
            test_align(str, str)
        end
    end

    @testset "vectors and single-line matrices" begin
        for str in (
            "A = [1 2; 333 4]\n",
            "A = [1 2 333 4]\n",
            "A = T[1 2; 333 4]\n",
            "A = [1, 2, 333, 4]\n",
            """
            A = [
                1
                333
            ]
            """,
            "A = [1, 333, f(2)]\n",
            "A = [1 2;;; 333 4]\n",
        )
            test_align(str, str)
        end

        # a single row on its own line
        test_align("A = [\n    1 2 333\n]\n", "A = [1 2 333]\n")
    end

    @testset "elements spanning several lines" begin
        str = """
        A = [
            begin
                1
            end 2
            333 4
        ]
        """
        test_align(str, str)
    end

    @testset "with align_matrix" begin
        # columns are aligned where possible ...
        str_ = """
        A = [
            1 22
              333    4
        ]
        """
        str = """
        A = [
            1    22
            333  4
        ]
        """
        test_align(str_, str; align_matrix = true)

        # ... and the source layout is kept otherwise
        str = """
        A = [
              1  22 # comment
            333   4
        ]
        """
        test_align(str, str; align_matrix = true)
    end

    @testset "other styles" begin
        str_ = """
        A = [
            a^2 + 2b*c 2a*b
            0 b^2
        ]
        """
        str = """
        A = [a^2 + 2b*c  2a*b
             0           b^2]
        """
        test_align(str_, str, YASStyle())

        test_align(str_, str, SciMLStyle())

        str = """
        A = [
            a^2 + 2b*c  2a*b
            0           b^2
        ]
        """
        test_align(str_, str, BlueStyle())
        test_align(str_, str, MinimalStyle())

        # MinimalStyle keeps the first row on the line of the opening bracket, where the
        # rows do not start in the same column: left alone
        for str in ("A = Float64[1 -2\n    -30 4]\n", "A = [1 -2\n    -30 4\n    5 6\n]\n")
            test_align(str, str, MinimalStyle())
        end
        str_ = "A = Float64[1 -2\n    -30 4]\n"
        test_align(str_, "A = Float64[1    -2\n            -30  4]\n", YASStyle())
        test_align(str_, "A = Float64[1    -2\n            -30  4]\n", SciMLStyle())
        test_align(str_, "A = Float64[\n    1    -2\n    -30  4\n]\n", BlueStyle())
    end
end

end # module
