module DNote

  # String methods used by the templates. They are refinements, so they
  # are not added to String for the rest of the program. A custom template
  # has them, since it is rendered where they are in effect.
  #
  # These methods are taken from Ruby Facets.
  module StringMethods

    refine ::String do

      # Provides a margin controlled string.
      #
      #   x = %Q{
      #         | This
      #         |   is
      #         |     margin controlled!
      #         }.margin
      #
      #  CREDIT: Trans
      def margin(n=0)
        d = ((/\A.*\n\s*(.)/.match(self)) ||
            (/\A\s*(.)/.match(self)))[1]
        return '' unless d
        if n == 0
          gsub(/\n\s*\Z/,'').gsub(/^\s*[#{d}]/, '')
        else
          gsub(/\n\s*\Z/,'').gsub(/^\s*[#{d}]/, ' ' * n)
        end
      end

      # Preserves relative tabbing.
      # The first non-empty line ends up with n spaces before nonspace.
      #
      #  CREDIT: Gavin Sinclair
      def tabto(n)
        if self =~ /^( *)\S/
          indent(n - $1.length)
        else
          self
        end
      end

      # Indent left or right by n spaces.
      #
      #  CREDIT: Gavin Sinclair
      #  CREDIT: Trans
      def indent(n)
        if n >= 0
          gsub(/^/, ' ' * n)
        else
          gsub(/^ {0,#{-n}}/, "")
        end
      end

      # Indent so that the least indented line starts at column n.
      def tabset(n)
        i = lines.map do |line|
          line.strip.empty? ? nil : line.index(/\S/)
        end
        x = i.compact.min
        t = n - x.to_i
        t = 0 if t < 0
        indent(t)
      end

    end

  end

end
